import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';

final MyGoRouter = GoRouter(
  initialLocation: '/splash_screen',
  routes: [
    GoRoute(path: '/splash_screen', builder: (context, state) => const SplashScreen(),),
    GoRoute(path: '/admin_panel', builder: (context, state) => const AdminPanel(),),
    GoRoute(path: "/home", builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: "/gko", builder: (context, state) => const GokOnumlerScreen()),
    GoRoute(path: "/eto", builder: (context, state) => const EtOnumlerScreen()),
    GoRoute(path: "/toh", builder: (context, state) => const TohumlarScreen()),

    // Защищаем экран моих объявлений (BildirisScreen)
    GoRoute(
        path: "/bil",
        redirect: (context, state) async {
          final apiService = ApiService();
          final String userNumber = await apiService.getCurrentUserNumber();

          if (userNumber.isEmpty) {
            return '/login'; // Если не залогинен — на вход
          }
          return null; // Если номер есть — пускаем внутрь
        },
        builder: (context, state) => const BildirisScreen()
    ),

    GoRoute(path: "/saz", builder: (context, state) => const SazlamalarScreen()),
    GoRoute(path: "/owner_panel", builder: (context,state) => const OwnerPanel()),
    GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen(),),

    GoRoute(path: "/hab", builder: (context, state) => const HabarlasmakScreen()),
    GoRoute(
      path: "/chat/:phone",
      builder: (context, state) {
        final extra = state.extra is Map ? state.extra as Map : const {};
        return HabarlasmakScreen(
          chatPhone: Uri.decodeComponent(state.pathParameters['phone'] ?? ""),
          chatAdminPhone: extra['admin_phone']?.toString(),
        );
      },
    ),

    GoRoute(
      path: '/add',
      redirect: (context, state) async {
        final apiService = ApiService();
        final String userNumber = await apiService.getCurrentUserNumber();

        if (userNumber.isEmpty) {
          return '/login';
        }
        return null;
      },
      builder: (context, state) => const AddProductScreen(),
    ),

    // НОВЫЙ МАРШРУТ ДЛЯ РЕДАКТИРОВАНИЯ ОБЪЯВЛЕНИЯ
    GoRoute(
      path: '/edit_product',
      redirect: (context, state) async {
        final apiService = ApiService();
        final String userNumber = await apiService.getCurrentUserNumber();

        if (userNumber.isEmpty) {
          return '/login'; // Защита: если сессия слетела, отправляем на авторизацию
        }
        return null;
      },
      builder: (context, state) {
        // Достаем объект продукта из extra параметров перехода
        final product = state.extra as Product;
        // Передаем его в конструктор экрана добавления для перехода в режим редактирования
        return AddProductScreen(productToEdit: product);
      },
    ),

    GoRoute(
      path: '/pdet',
      builder: (context, state) {
        final product = state.extra as Product;
        return ProductDetailScreen(product: product);
      },
    ),
  ],
);
