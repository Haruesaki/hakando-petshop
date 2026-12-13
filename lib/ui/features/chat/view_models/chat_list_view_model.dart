import 'package:flutter/foundation.dart';

import '../../../../data/repositories/chat_repository.dart';
import '../../../../domain/models/chat_models.dart';

/// ViewModel untuk layar 13 - Daftar Chat.
class ChatListViewModel extends ChangeNotifier {
  ChatListViewModel({ChatRepository? chatRepository})
      : _chatRepository = chatRepository ?? ChatRepository.shared {
    _chatRepository.threadsListenable.addListener(notifyListeners);
  }

  final ChatRepository _chatRepository;

  ChatListFilter _selectedFilter = ChatListFilter.semua;
  String _searchQuery = '';

  ChatListFilter get selectedFilter => _selectedFilter;

  String get searchQuery => _searchQuery;

  int get unreadThreadCount => _chatRepository.unreadThreadCount;

  List<ChatThread> get threads => _chatRepository.filterThreads(
        filter: _selectedFilter,
        query: _searchQuery,
      );

  void selectFilter(ChatListFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void markThreadRead(String threadId) {
    _chatRepository.markThreadRead(threadId);
  }

  @override
  void dispose() {
    _chatRepository.threadsListenable.removeListener(notifyListeners);
    super.dispose();
  }
}
