import 'package:flutter/foundation.dart';
import 'package:vocap_app/models/vocabulary.dart';

@immutable
sealed class VocabListState {
  const VocabListState();
}

class VocabListInitial extends VocabListState {
  const VocabListInitial();
}

class VocabListLoading extends VocabListState {
  const VocabListLoading();
}

class VocabListLoaded extends VocabListState {
  final List<Vocabulary> vocabularies;
  final bool isFiltered;

  const VocabListLoaded({
    required this.vocabularies,
    this.isFiltered = false,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VocabListLoaded &&
        listEquals(other.vocabularies, vocabularies) &&
        other.isFiltered == isFiltered;
  }

  @override
  int get hashCode => Object.hash(Object.hashAll(vocabularies), isFiltered);
}

class VocabListEmpty extends VocabListState {
  final bool isFiltered;

  const VocabListEmpty({this.isFiltered = false});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VocabListEmpty && other.isFiltered == isFiltered;
  }

  @override
  int get hashCode => isFiltered.hashCode;
}

class VocabListError extends VocabListState {
  final String message;

  const VocabListError(this.message);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VocabListError && other.message == message;
  }

  @override
  int get hashCode => message.hashCode;
}
