import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../domain/models/catalog_models.dart';
import '../../../../domain/models/chat_models.dart';

/// ViewModel untuk layar 11 - Chat Seller.
class ChatRoomViewModel extends ChangeNotifier {
  ChatRoomViewModel({
    ChatRepository? chatRepository,
    CatalogRepository? catalogRepository,
    this.threadId = 'thread-seller',
    ProductItem? initialProduct,
    this.orderId,
  })  : _chatRepository = chatRepository ?? ChatRepository.shared,
        _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    if (threadId == 'thread-seller' && initialProduct != null) {
      _chatRepository.openSellerThread(
        product: initialProduct,
        orderId: orderId,
      );
    } else {
      _chatRepository.markThreadRead(threadId);
    }
    _chatRepository.threadsListenable.addListener(notifyListeners);
  }

  final ChatRepository _chatRepository;
  final CatalogRepository _catalogRepository;
  final String threadId;
  final String? orderId;

  ChatThread get thread => _chatRepository.getThreadById(threadId);

  List<ChatMessage> get messages => thread.messages;

  ProductItem? get pinnedProduct => thread.pinnedProduct;

  List<String> get quickReplies => ChatRepository.quickReplies;

  List<ProductItem> get attachableProducts =>
      _catalogRepository.getAllProducts();

  void sendMessage(String text, {ProductItem? attachedProduct}) {
    _chatRepository.sendMessage(
      threadId: threadId,
      text: text,
      attachedProduct: attachedProduct,
    );
  }

  void sendQuickReply(String replyText) {
    sendMessage(replyText);
  }

  void askAboutPinnedProduct() {
    final product = pinnedProduct;
    if (product == null) return;
    sendMessage(
      'Halo kak, apakah ${product.name} masih ready dan expired aman?',
      attachedProduct: product,
    );
  }

  @override
  void dispose() {
    _chatRepository.threadsListenable.removeListener(notifyListeners);
    super.dispose();
  }
}
