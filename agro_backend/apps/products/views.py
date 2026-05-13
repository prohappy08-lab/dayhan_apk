"""APIView для списка, создания и удаления товаров."""
from django.core.paginator import EmptyPage, Paginator
from rest_framework import status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Product
from .serializers import ProductSerializer


class ProductListCreateAPIView(APIView):
    """Обрабатывает GET /products и POST /products."""

    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser]

    def get(self, request):
        """Возвращает список товаров с фильтрами и простой пагинацией."""
        try:
            queryset = Product.objects.all()
            category = request.query_params.get("category")
            user_number = request.query_params.get("user_number")
            page = request.query_params.get("_page")
            limit = request.query_params.get("_limit")

            if category:
                valid_categories = [choice[0] for choice in Product.CATEGORY_CHOICES]
                if category not in valid_categories:
                    return Response(
                        {"detail": "Неверная категория товара."},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                queryset = queryset.filter(category=category)

            if user_number:
                queryset = queryset.filter(user_number=user_number)

            if page is not None or limit is not None:
                try:
                    page_number = int(page or 1)
                    page_limit = int(limit or 10)
                except ValueError:
                    return Response(
                        {"detail": "Параметры _page и _limit должны быть числами."},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                if page_number < 1 or page_limit < 1:
                    return Response(
                        {"detail": "Параметры _page и _limit должны быть больше нуля."},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                paginator = Paginator(queryset, page_limit)
                try:
                    queryset = paginator.page(page_number).object_list
                except EmptyPage:
                    queryset = Product.objects.none()

            serializer = ProductSerializer(queryset, many=True, context={"request": request})
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при получении товаров.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

    def post(self, request):
        """Создаёт новый товар из multipart/form-data."""
        try:
            serializer = ProductSerializer(data=request.data, context={"request": request})
            if serializer.is_valid():
                product = serializer.save()
                response_serializer = ProductSerializer(product, context={"request": request})
                return Response(response_serializer.data, status=status.HTTP_201_CREATED)

            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при создании товара.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class ProductDeleteAPIView(APIView):
    """Обрабатывает DELETE /products/<id>/."""

    permission_classes = [AllowAny]

    def delete(self, request, pk):
        """Удаляет товар и связанный файл изображения."""
        try:
            try:
                product = Product.objects.get(pk=pk)
            except Product.DoesNotExist:
                return Response(
                    {"detail": "Товар не найден."},
                    status=status.HTTP_404_NOT_FOUND,
                )

            if product.image:
                product.image.delete(save=False)

            product.delete()
            return Response({"detail": "Товар удалён."}, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при удалении товара.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
