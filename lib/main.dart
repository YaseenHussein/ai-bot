import 'package:chat_bot_ai/feature/chat/data/repositories/chat_history_repository_impl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:chat_bot_ai/feature/chat/data/repositories/chat_repository_impl.dart';
import 'package:chat_bot_ai/feature/chat/logic/chat_cubit.dart';
import 'package:chat_bot_ai/feature/chat/presentation/views/chat_view.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  
  // تهيئة Hive لحفظ سجل المحادثات
  await Hive.initFlutter();
  await Hive.openBox('chat_sessions_box');

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('ar'),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat Bot AI',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system, // يدعم ثيم النظام تلقائياً
      home: BlocProvider(
        create: (_) => ChatCubit(
          chatHistoryRepository: ChatHistoryRepositoryImpl(),
          chatRepository: ChatRepositoryImpl(),
        ),
        child: const ChatView(),
      ),
    );
  }
}
