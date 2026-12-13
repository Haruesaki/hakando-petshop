import 'catalog_models.dart';

/// Pengirim pesan dalam percakapan chat Hakando.
enum ChatMessageSender {
  buyer,
  seller,
}

/// Satu pesan percakapan di layar 11 - Chat Seller.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timeLabel,
    this.isRead = true,
    this.attachedProduct,
  });

  final String id;
  final ChatMessageSender sender;
  final String text;
  final String timeLabel;
  final bool isRead;
  final ProductItem? attachedProduct;
}

/// Thread percakapan pada layar 13 - Daftar Chat dan 11 - Chat Seller.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.title,
    this.roleTag,
    required this.isOnline,
    required this.responseHint,
    required this.lastMessage,
    required this.lastTimeLabel,
    this.unreadCount = 0,
    this.isOrderInfo = false,
    this.orderId,
    this.pinnedProduct,
    this.messages = const [],
  });

  final String id;
  final String title;
  final String? roleTag;
  final bool isOnline;
  final String responseHint;
  final String lastMessage;
  final String lastTimeLabel;
  final int unreadCount;
  final bool isOrderInfo;
  final String? orderId;
  final ProductItem? pinnedProduct;
  final List<ChatMessage> messages;

  ChatThread copyWith({
    String? lastMessage,
    String? lastTimeLabel,
    int? unreadCount,
    ProductItem? pinnedProduct,
    bool clearPinnedProduct = false,
    List<ChatMessage>? messages,
  }) {
    return ChatThread(
      id: id,
      title: title,
      roleTag: roleTag,
      isOnline: isOnline,
      responseHint: responseHint,
      lastMessage: lastMessage ?? this.lastMessage,
      lastTimeLabel: lastTimeLabel ?? this.lastTimeLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      isOrderInfo: isOrderInfo,
      orderId: orderId,
      pinnedProduct:
          clearPinnedProduct ? null : (pinnedProduct ?? this.pinnedProduct),
      messages: messages ?? this.messages,
    );
  }
}
