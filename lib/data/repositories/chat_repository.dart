import 'package:flutter/foundation.dart';

import '../../domain/models/catalog_models.dart';
import '../../domain/models/chat_models.dart';
import '../services/api_config.dart';
import 'catalog_repository.dart';

/// Filter kategori daftar percakapan pada layar 13 - Daftar Chat.
enum ChatListFilter {
  semua('Semua'),
  belumDibaca('Belum Dibaca'),
  infoPesanan('Info Pesanan');

  const ChatListFilter(this.label);
  final String label;
}

/// Repository lokal untuk mengelola daftar percakapan & pesan chat Hakando.
class ChatRepository {
  ChatRepository({
    List<ChatThread>? initialThreads,
    CatalogRepository? catalogRepository,
    bool? enableRemoteApi,
  }) : threadsListenable = ValueNotifier<List<ChatThread>>(
          List.unmodifiable(
            _resolveInitialThreads(
              initialThreads: initialThreads,
              catalogRepository: catalogRepository,
              enableRemoteApi: enableRemoteApi,
            ),
          ),
        );

  static List<ChatThread> _resolveInitialThreads({
    List<ChatThread>? initialThreads,
    CatalogRepository? catalogRepository,
    bool? enableRemoteApi,
  }) {
    if (initialThreads != null) return initialThreads;
    final isRemote = enableRemoteApi ?? ApiConfig.isConfigured;
    if (isRemote) return const <ChatThread>[];
    return _seedThreads(catalogRepository ?? CatalogRepository.shared);
  }

  static final ChatRepository shared = ChatRepository();

  static const List<String> quickReplies = [
    'Apakah stok ready?',
    'Expired kapan?',
    'Bisa kirim hari ini?',
  ];

  final ValueNotifier<List<ChatThread>> threadsListenable;

  List<ChatThread> get threads => threadsListenable.value;

  int get totalUnreadCount =>
      threads.fold(0, (sum, thread) => sum + thread.unreadCount);

  int get unreadThreadCount =>
      threads.where((thread) => thread.unreadCount > 0).length;

  ChatThread getThreadById(String threadId) {
    for (final thread in threads) {
      if (thread.id == threadId) return thread;
    }
    if (threads.isNotEmpty) return threads.first;
    return ChatThread(
      id: threadId,
      title: 'Hakando Official Store',
      roleTag: 'Seller',
      isOnline: true,
      responseHint: 'Online • Siap membantu',
      lastMessage: '',
      lastTimeLabel: '',
      unreadCount: 0,
      messages: const [],
    );
  }

  ChatThread openSellerThread({ProductItem? product, String? orderId}) {
    const sellerId = 'thread-seller';
    final current = getThreadById(sellerId);
    final updated = current.copyWith(
      unreadCount: 0,
      pinnedProduct: product,
    );
    _replaceThread(updated);
    return updated;
  }

  void markThreadRead(String threadId) {
    final current = getThreadById(threadId);
    if (current.unreadCount == 0) return;
    _replaceThread(current.copyWith(unreadCount: 0));
  }

  List<ChatThread> filterThreads({
    ChatListFilter filter = ChatListFilter.semua,
    String query = '',
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return threads.where((thread) {
      switch (filter) {
        case ChatListFilter.semua:
          break;
        case ChatListFilter.belumDibaca:
          if (thread.unreadCount <= 0) return false;
        case ChatListFilter.infoPesanan:
          if (!thread.isOrderInfo) return false;
      }

      if (normalizedQuery.isNotEmpty) {
        final matchTitle =
            thread.title.toLowerCase().contains(normalizedQuery);
        final matchLast =
            thread.lastMessage.toLowerCase().contains(normalizedQuery);
        final matchProduct = thread.pinnedProduct?.name
                .toLowerCase()
                .contains(normalizedQuery) ??
            false;
        if (!matchTitle && !matchLast && !matchProduct) {
          return false;
        }
      }

      return true;
    }).toList(growable: false);
  }

  void sendMessage({
    required String threadId,
    required String text,
    ProductItem? attachedProduct,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty && attachedProduct == null) return;

    final thread = getThreadById(threadId);
    final timeLabel = _currentTimeLabel();
    final messageText = trimmed.isNotEmpty
        ? trimmed
        : 'Tanya produk: ${attachedProduct?.name ?? ''}';

    final buyerMessage = ChatMessage(
      id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
      sender: ChatMessageSender.buyer,
      text: messageText,
      timeLabel: timeLabel,
      isRead: true,
      attachedProduct: attachedProduct,
    );

    final updatedMessages = [...thread.messages, buyerMessage];
    final reply = _buildContextualAutoReply(messageText, thread);
    if (reply != null) {
      updatedMessages.add(
        ChatMessage(
          id: 'reply-${DateTime.now().microsecondsSinceEpoch}',
          sender: ChatMessageSender.seller,
          text: reply,
          timeLabel: timeLabel,
          isRead: true,
        ),
      );
    }

    final latestText = updatedMessages.last.text;
    final updatedThread = thread.copyWith(
      messages: List.unmodifiable(updatedMessages),
      lastMessage: latestText,
      lastTimeLabel: timeLabel,
      unreadCount: 0,
    );

    _replaceThread(updatedThread);
  }

  String? _buildContextualAutoReply(String messageText, ChatThread thread) {
    final lower = messageText.toLowerCase();
    if (lower.contains('stok') || lower.contains('ready')) {
      return 'Stok masih tersedia ya kak! Silakan langsung di-checkout sebelum kehabisan.';
    }
    if (lower.contains('expired') || lower.contains('kadaluarsa')) {
      return 'Untuk produk batch terbaru masa kedaluwarsa masih panjang hingga akhir 2027 ya kak.';
    }
    if (lower.contains('kirim') || lower.contains('hari ini')) {
      return 'Order sebelum pukul 16.00 WIB akan langsung kami serahkan ke kurir hari ini juga ya kak!';
    }
    if (thread.id == 'thread-seller' || thread.id == 'thread-care') {
      return 'Terima kasih sudah menghubungi ${thread.title}. Admin kami siap membantu kebutuhan anabul kakak!';
    }
    return null;
  }

  void _replaceThread(ChatThread updated) {
    final exists = threads.any((t) => t.id == updated.id);
    threadsListenable.value = List.unmodifiable(
      exists
          ? threads.map((t) => t.id == updated.id ? updated : t)
          : [updated, ...threads],
    );
  }

  static String _currentTimeLabel() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static List<ChatThread> _seedThreads(CatalogRepository catalog) {
    final products = catalog.getAllProducts();
    if (products.isEmpty) return const <ChatThread>[];
    final royalCanin = products.firstWhere(
      (p) => p.id == 'prod-1',
      orElse: () => products.first,
    );

    return [
      ChatThread(
        id: 'thread-seller',
        title: 'Hakando Official Store',
        roleTag: 'Seller',
        isOnline: true,
        responseHint: 'Online • Biasa membalas < 5 menit',
        lastMessage: 'Halo kak Siti! Ready ya, stok masih aman...',
        lastTimeLabel: '09:40',
        unreadCount: 2,
        pinnedProduct: royalCanin,
        messages: const [
          ChatMessage(
            id: 'm1',
            sender: ChatMessageSender.buyer,
            text: 'Halo kak, apakah stok Royal Canin 2kg masih ready?',
            timeLabel: '09:38',
          ),
          ChatMessage(
            id: 'm2',
            sender: ChatMessageSender.seller,
            text:
                'Halo kak Siti! Ready ya, stok masih aman dan expired 2027. Siap dikirim hari ini juga.',
            timeLabel: '09:40',
          ),
          ChatMessage(
            id: 'm3',
            sender: ChatMessageSender.buyer,
            text: 'Baik kak, saya checkout sekarang ya.',
            timeLabel: '09:41',
          ),
        ],
      ),
      const ChatThread(
        id: 'thread-care',
        title: 'Konsultasi Care Hakando',
        isOnline: true,
        responseHint: 'Online • Tim nutrisi & perawatan anabul',
        lastMessage: 'Untuk bulu rontok bisa coba vitamin omega...',
        lastTimeLabel: 'Kemarin',
        unreadCount: 1,
        messages: [
          ChatMessage(
            id: 'c1',
            sender: ChatMessageSender.buyer,
            text: 'Kak, kucingku akhir-akhir ini bulunya agak rontok.',
            timeLabel: 'Kemarin',
          ),
          ChatMessage(
            id: 'c2',
            sender: ChatMessageSender.seller,
            text:
                'Untuk bulu rontok bisa coba vitamin omega-3 rutin 1 kali sehari dan sisir halus 2 hari sekali ya kak.',
            timeLabel: 'Kemarin',
          ),
        ],
      ),
      const ChatThread(
        id: 'thread-order-1',
        title: 'Info Pesanan #HKD-20261205',
        isOnline: false,
        responseHint: 'Pembaruan status pengiriman otomatis',
        lastMessage: 'Pesananmu sedang dalam perjalanan ke kurir.',
        lastTimeLabel: '5 Des',
        unreadCount: 0,
        isOrderInfo: true,
        orderId: '#HKD-20261205',
        messages: [
          ChatMessage(
            id: 'o1',
            sender: ChatMessageSender.seller,
            text:
                'Pesanan #HKD-20261205 telah dikemas dan diserahkan ke kurir Reguler.',
            timeLabel: '5 Des',
          ),
          ChatMessage(
            id: 'o2',
            sender: ChatMessageSender.seller,
            text: 'Pesananmu sedang dalam perjalanan ke kurir.',
            timeLabel: '5 Des',
          ),
        ],
      ),
      const ChatThread(
        id: 'thread-promo',
        title: 'Promo Sahabat Hakando',
        isOnline: false,
        responseHint: 'Info voucher & penawaran spesial Hakando',
        lastMessage: 'Voucher diskon 20% makanan kucing siap!',
        lastTimeLabel: '1 Des',
        unreadCount: 0,
        messages: [
          ChatMessage(
            id: 'p1',
            sender: ChatMessageSender.seller,
            text:
                'Voucher diskon promo Hakando HEMAT15 potongan Rp 15.000 sudah aktif untuk belanja min. Rp 100.000!',
            timeLabel: '1 Des',
          ),
        ],
      ),
    ];
  }
}
