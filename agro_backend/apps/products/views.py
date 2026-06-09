import json
from urllib.parse import unquote, urlparse

from django.conf import settings
from django.core.paginator import EmptyPage, Paginator
from rest_framework import status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Product, ProductImage
from .serializers import MAX_PRODUCT_IMAGES, ProductSerializer, validate_uploaded_image


GALLERY_FILE_FIELDS = ("images", "images[]", "gallery_images", "galleryImages")
NEW_FILE_FIELDS = ("new_images", "new_images[]")


def _collect_files(request, field_names):
    files = []
    for field_name in field_names:
        files.extend(request.FILES.getlist(field_name))
    return files


def _validation_error(detail, status_code=status.HTTP_400_BAD_REQUEST):
    return Response({"detail": detail}, status=status_code)


def _validate_gallery_files(files):
    for image in files:
        validate_uploaded_image(image)


def _parse_json_list(value):
    if value in (None, ""):
        return None
    if isinstance(value, list):
        return value
    if isinstance(value, tuple):
        return list(value)

    try:
        parsed = json.loads(str(value))
    except json.JSONDecodeError:
        parsed = [value]

    if isinstance(parsed, list):
        return parsed

    return [parsed]


def _existing_image_refs(request):
    if "existing_images" not in request.data:
        return None

    values = request.data.getlist("existing_images")
    if len(values) == 1:
        return _parse_json_list(values[0])

    return values


def _stored_name_from_ref(ref):
    if not ref:
        return ""

    raw = str(ref).strip()
    parsed_path = unquote(urlparse(raw).path)
    media_url = settings.MEDIA_URL or "/media/"
    media_path = unquote(urlparse(media_url).path or media_url)

    candidates = [raw, parsed_path]
    for candidate in candidates:
        if not candidate:
            continue
        if media_path and candidate.startswith(media_path):
            return candidate[len(media_path):].lstrip("/")
        if "/media/" in candidate:
            return candidate.split("/media/", 1)[1].lstrip("/")
        if candidate.startswith("products/"):
            return candidate
        if candidate.startswith("/products/"):
            return candidate.lstrip("/")

    return ""


def _current_image_names(product):
    names = []
    if product.image:
        names.append(product.image.name)
    for gallery_image in product.gallery_images.all():
        if gallery_image.image:
            names.append(gallery_image.image.name)
    return names


def _replace_product_images(product, existing_refs, new_files):
    current_names = set(_current_image_names(product))
    keep_names = []

    for ref in existing_refs or []:
        stored_name = _stored_name_from_ref(ref)
        if not stored_name:
            continue
        if stored_name not in current_names:
            return _validation_error("Unknown existing product image.")
        if stored_name not in keep_names:
            keep_names.append(stored_name)

    if len(keep_names) + len(new_files) > MAX_PRODUCT_IMAGES:
        return _validation_error(f"A product can have at most {MAX_PRODUCT_IMAGES} images.")

    try:
        _validate_gallery_files(new_files)
    except Exception as exc:
        return _validation_error(str(exc))

    ProductImage.objects.filter(product=product).delete()

    if not keep_names and not new_files:
        product.image = None
        product.save(update_fields=["image"])
        return None

    remaining_new_files = list(new_files)
    if keep_names:
        product.image.name = keep_names[0]
        product.save(update_fields=["image"])
        gallery_old_names = keep_names[1:]
    else:
        product.image = remaining_new_files.pop(0)
        product.save(update_fields=["image"])
        gallery_old_names = []

    position = 1
    for image_name in gallery_old_names:
        ProductImage.objects.create(product=product, image=image_name, position=position)
        position += 1

    for image_file in remaining_new_files:
        ProductImage.objects.create(product=product, image=image_file, position=position)
        position += 1

    return None


class ProductListCreateAPIView(APIView):
    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser]

    def get(self, request):
        try:
            queryset = Product.objects.prefetch_related("gallery_images").all()
            category = request.query_params.get("category")
            user_number = request.query_params.get("user_number")
            page = request.query_params.get("_page")
            limit = request.query_params.get("_limit")

            if category:
                valid_categories = [choice[0] for choice in Product.CATEGORY_CHOICES]
                if category not in valid_categories:
                    return _validation_error("Invalid product category.")
                queryset = queryset.filter(category=category)

            if user_number:
                queryset = queryset.filter(user_number=user_number)

            if page is not None or limit is not None:
                try:
                    page_number = int(page or 1)
                    page_limit = int(limit or 10)
                except ValueError:
                    return _validation_error("_page and _limit must be numbers.")

                if page_number < 1 or page_limit < 1:
                    return _validation_error("_page and _limit must be greater than zero.")

                paginator = Paginator(queryset, page_limit)
                try:
                    queryset = paginator.page(page_number).object_list
                except EmptyPage:
                    queryset = Product.objects.none()

            serializer = ProductSerializer(queryset, many=True, context={"request": request})
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Server error while loading products.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

    def post(self, request):
        try:
            cover_file = request.FILES.get("image")
            gallery_files = _collect_files(request, GALLERY_FILE_FIELDS)

            if cover_file is None and gallery_files:
                cover_after_save = gallery_files[0]
                gallery_files = gallery_files[1:]
            else:
                cover_after_save = None

            image_count = (1 if cover_file or cover_after_save else 0) + len(gallery_files)
            if image_count > MAX_PRODUCT_IMAGES:
                return _validation_error(f"A product can have at most {MAX_PRODUCT_IMAGES} images.")

            try:
                _validate_gallery_files(([cover_after_save] if cover_after_save else []) + gallery_files)
            except Exception as exc:
                return _validation_error(str(exc))

            serializer = ProductSerializer(data=request.data, context={"request": request})
            if not serializer.is_valid():
                return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

            product = serializer.save()
            if cover_after_save is not None:
                product.image = cover_after_save
                product.save(update_fields=["image"])

            for position, image_file in enumerate(gallery_files, start=1):
                ProductImage.objects.create(product=product, image=image_file, position=position)

            response_serializer = ProductSerializer(product, context={"request": request})
            return Response(response_serializer.data, status=status.HTTP_201_CREATED)
        except Exception as exc:
            return Response(
                {"detail": "Server error while creating product.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class ProductDeleteAPIView(APIView):
    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser]

    def put(self, request, pk):
        try:
            try:
                product = Product.objects.prefetch_related("gallery_images").get(pk=pk)
            except Product.DoesNotExist:
                return _validation_error("Product not found.", status.HTTP_404_NOT_FOUND)

            old_image = product.image
            serializer = ProductSerializer(product, data=request.data, context={"request": request})
            if not serializer.is_valid():
                return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

            updated_product = serializer.save()
            if old_image and updated_product.image and old_image.name != updated_product.image.name:
                old_image.delete(save=False)

            existing_refs = _existing_image_refs(request)
            new_files = _collect_files(request, NEW_FILE_FIELDS + GALLERY_FILE_FIELDS)
            if existing_refs is not None or new_files:
                image_error = _replace_product_images(updated_product, existing_refs, new_files)
                if image_error is not None:
                    return image_error
                updated_product._prefetched_objects_cache = {}

            response_serializer = ProductSerializer(updated_product, context={"request": request})
            return Response(response_serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Server error while updating product.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

    def delete(self, request, pk):
        try:
            try:
                product = Product.objects.prefetch_related("gallery_images").get(pk=pk)
            except Product.DoesNotExist:
                return _validation_error("Product not found.", status.HTTP_404_NOT_FOUND)

            for gallery_image in product.gallery_images.all():
                if gallery_image.image:
                    gallery_image.image.delete(save=False)

            if product.image:
                product.image.delete(save=False)

            product.delete()
            return Response({"detail": "Product deleted."}, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Server error while deleting product.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
