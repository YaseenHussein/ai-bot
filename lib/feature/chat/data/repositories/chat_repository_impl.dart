import 'package:chat_bot_ai/constance/constance.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_request_model.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_response_model.dart';
import 'package:chat_bot_ai/feature/chat/data/repositories/chat_repository.dart';
import 'package:chat_bot_ai/services/api_client.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ApiClient _apiClient;

  ChatRepositoryImpl({ApiClient? apiClient})
    : _apiClient =
          apiClient ??
          ApiClient(
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': ConstanceApp.apiKey,
            },
          );

  @override
  Future<ChatResponseModel> sendMessage(
    String input, {
    String? previousInteractionId,
  }) async {
    final requestModel = ChatRequestModel(
      input: input,
      previousInteractionId: previousInteractionId,
    );

    final response = await _apiClient.post<Map<String, dynamic>>(
      ConstanceApp.apiUrl,
      data: requestModel.toJson(),
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Empty response from API');
    }

    return ChatResponseModel.fromJson(data);
  }
}
