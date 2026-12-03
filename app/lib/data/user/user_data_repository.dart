import 'dart:io';

import 'package:characters/characters.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/bible/chapter_nav.dart';
import '../../core/clock.dart';
import 'user_database.dart';

typedef VerseKey = ({int book, int chapter, int verse});

const kMaxNoteLength = 2000;
const kHighlightColorCount = 6;

/// Marcas de um capítulo, chaveadas pelo número do versículo.
class VerseMarks {
  const VerseMarks({
    this.colors = const {},
    this.notes = const {},
    this.favorites = const {},
  });
  final Map<int, int> colors;
  final Set<int> notes;
  final Set<int> favorites;
}

enum MarkKind { highlight, note, favorite }

typedef PlanEnrollmentRow = ({String id, String planId, String startDay});

/// Pedido do diário de oração (linha da tabela prayer_requests).
typedef PrayerRow = PrayerRequest;

class MarkEntry {
  const MarkEntry({
    required this.ref,
    required this.updatedAt,
    this.color,
    this.note,
  });
  final VerseKey ref;
  final int? color;
  final String? note;
  final DateTime updatedAt;
}

/// Leitura e escrita dos dados do usuário. Uma linha por versículo (ou
/// capítulo): marcar de novo reaproveita a linha e "remover" só grava
/// deleted_at, para a sincronização futura saber o que foi apagado.
class UserDataRepository {
  UserDataRepository(this._db, this._clock);
  final UserDatabase _db;
  final Clock _clock;
  static const _uuid = Uuid();

  int get _now => _clock.now().toUtc().millisecondsSinceEpoch;

  // ---------- Destaques ----------

  Future<void> setHighlight(VerseKey v, int color) async {
    return _db.transaction(() async {
      if (color < 0 || color >= kHighlightColorCount) {
        throw ArgumentError.value(color, 'color', 'deve estar entre 0 e 5');
      }
      final t = _db.highlights;
      final row =
          (await (_db.select(t)..where(
                    (h) =>
                        h.book.equals(v.book) &
                        h.chapter.equals(v.chapter) &
                        h.verse.equals(v.verse),
                  ))
                  .get())
              .firstOrNull;
      final now = _now;
      if (row == null) {
        await _db
            .into(t)
            .insert(
              HighlightsCompanion.insert(
                id: _uuid.v4(),
                book: v.book,
                chapter: v.chapter,
                verse: v.verse,
                color: color,
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_db.update(t)..where((h) => h.id.equals(row.id))).write(
          HighlightsCompanion(
            color: Value(color),
            updatedAt: Value(now),
            deletedAt: const Value(null),
          ),
        );
      }
    });
  }

  Future<void> removeHighlight(VerseKey v) async {
    final t = _db.highlights;
    await (_db.update(t)..where(
          (h) =>
              h.book.equals(v.book) &
              h.chapter.equals(v.chapter) &
              h.verse.equals(v.verse) &
              h.deletedAt.isNull(),
        ))
        .write(
          HighlightsCompanion(updatedAt: Value(_now), deletedAt: Value(_now)),
        );
  }

  // ---------- Anotações ----------

  /// Salva a anotação. Texto vazio (ou só espaços) remove.
  Future<void> saveNote(VerseKey v, String body) async {
    return _db.transaction(() async {
      var text = body.trim();
      // Conta caracteres de verdade (emoji = 1), como o campo de texto conta.
      if (text.characters.length > kMaxNoteLength) {
        text = text.characters.take(kMaxNoteLength).toString();
      }
      final t = _db.notes;
      final row =
          (await (_db.select(t)..where(
                    (n) =>
                        n.book.equals(v.book) &
                        n.chapter.equals(v.chapter) &
                        n.verse.equals(v.verse),
                  ))
                  .get())
              .firstOrNull;
      final now = _now;
      if (text.isEmpty) {
        if (row != null && row.deletedAt == null) {
          await (_db.update(t)..where((n) => n.id.equals(row.id))).write(
            NotesCompanion(updatedAt: Value(now), deletedAt: Value(now)),
          );
        }
        return;
      }
      if (row == null) {
        await _db
            .into(t)
            .insert(
              NotesCompanion.insert(
                id: _uuid.v4(),
                book: v.book,
                chapter: v.chapter,
                verse: v.verse,
                body: text,
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_db.update(t)..where((n) => n.id.equals(row.id))).write(
          NotesCompanion(
            body: Value(text),
            updatedAt: Value(now),
            deletedAt: const Value(null),
          ),
        );
      }
    });
  }

  Future<String?> noteFor(VerseKey v) async {
    final row =
        await (_db.select(_db.notes)..where(
              (n) =>
                  n.book.equals(v.book) &
                  n.chapter.equals(v.chapter) &
                  n.verse.equals(v.verse) &
                  n.deletedAt.isNull(),
            ))
            .get();
    return row.firstOrNull?.body;
  }

  // ---------- Favoritos ----------

  Future<void> toggleFavorite(VerseKey v) async {
    return _db.transaction(() async {
      final t = _db.favorites;
      final row =
          (await (_db.select(t)..where(
                    (f) =>
                        f.book.equals(v.book) &
                        f.chapter.equals(v.chapter) &
                        f.verse.equals(v.verse),
                  ))
                  .get())
              .firstOrNull;
      final now = _now;
      if (row == null) {
        await _db
            .into(t)
            .insert(
              FavoritesCompanion.insert(
                id: _uuid.v4(),
                book: v.book,
                chapter: v.chapter,
                verse: v.verse,
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_db.update(t)..where((f) => f.id.equals(row.id))).write(
          FavoritesCompanion(
            updatedAt: Value(now),
            deletedAt: Value(row.deletedAt == null ? now : null),
          ),
        );
      }
    });
  }

  // ---------- Marcas de um capítulo ----------

  Stream<VerseMarks> watchChapterMarks(int book, int chapter) {
    const where = 'book = ? AND chapter = ? AND deleted_at IS NULL';
    return _db
        .customSelect(
          "SELECT 'h' AS k, verse, color AS c FROM highlights WHERE $where "
          "UNION ALL SELECT 'n', verse, 0 FROM notes WHERE $where "
          "UNION ALL SELECT 'f', verse, 0 FROM favorites WHERE $where",
          variables: [
            for (var i = 0; i < 3; i++) ...[
              Variable.withInt(book),
              Variable.withInt(chapter),
            ],
          ],
          readsFrom: {_db.highlights, _db.notes, _db.favorites},
        )
        .watch()
        .map((rows) {
          final colors = <int, int>{};
          final notes = <int>{}, favorites = <int>{};
          for (final r in rows) {
            final verse = r.read<int>('verse');
            switch (r.read<String>('k')) {
              case 'h':
                colors[verse] = r.read<int>('c');
              case 'n':
                notes.add(verse);
              default:
                favorites.add(verse);
            }
          }
          return VerseMarks(colors: colors, notes: notes, favorites: favorites);
        });
  }

  // ---------- Capítulos lidos ----------

  /// Marca ou desmarca o capítulo. Devolve true se algo mudou.
  Future<bool> setChapterRead(int book, int chapter, bool read) async {
    return _db.transaction(() async {
      final t = _db.chapterReads;
      final row =
          await (_db.select(t)
                ..where((c) => c.book.equals(book) & c.chapter.equals(chapter)))
              .getSingleOrNull();
      final isRead = row != null && row.deletedAt == null;
      if (isRead == read) return false;
      final now = _now;
      if (row == null) {
        await _db
            .into(t)
            .insert(
              ChapterReadsCompanion.insert(
                id: _uuid.v4(),
                book: book,
                chapter: chapter,
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_db.update(t)..where((c) => c.id.equals(row.id))).write(
          ChapterReadsCompanion(
            updatedAt: Value(now),
            deletedAt: Value(read ? null : now),
          ),
        );
      }
      return true;
    });
  }

  Stream<Set<int>> watchReadChapterIndexes() {
    final t = _db.chapterReads;
    return (_db.select(t)..where((c) => c.deletedAt.isNull())).watch().map(
      (rows) => {
        for (final r in rows)
          if (isValidPos(ChapterPos(r.book, r.chapter)))
            chapterIndex(ChapterPos(r.book, r.chapter)),
      },
    );
  }

  Stream<Set<int>> watchReadChaptersOfBook(int book) {
    final t = _db.chapterReads;
    return (_db.select(t)
          ..where((c) => c.book.equals(book) & c.deletedAt.isNull()))
        .watch()
        .map((rows) => {for (final r in rows) r.chapter});
  }

  // ---------- Dias de atividade ----------

  Future<void> addActivity(String day, String kind) async {
    return _db.transaction(() async {
      final t = _db.activityDays;
      final row = await (_db.select(
        t,
      )..where((d) => d.day.equals(day))).getSingleOrNull();
      if (row == null) {
        await _db
            .into(t)
            .insert(
              ActivityDaysCompanion.insert(
                day: day,
                kinds: kind,
                updatedAt: _now,
              ),
            );
        return;
      }
      final kinds = row.kinds.split(',').toSet();
      if (kinds.add(kind)) {
        await (_db.update(t)..where((d) => d.day.equals(day))).write(
          ActivityDaysCompanion(
            kinds: Value(kinds.join(',')),
            updatedAt: Value(_now),
          ),
        );
      }
    });
  }

  Stream<Set<String>> watchActiveDays() => _db
      .select(_db.activityDays)
      .watch()
      .map((rows) => {for (final r in rows) r.day});

  // ---------- Devocional ----------

  /// Marca o devocional da data [dayKey] ('AAAA-MM-DD') como lido.
  Future<void> markDevotionalRead(String dayKey) => _db.transaction(() async {
    final t = _db.devotionalReads;
    final row = (await (_db.select(
      t,
    )..where((d) => d.dayKey.equals(dayKey))).get()).firstOrNull;
    final now = _now;
    if (row == null) {
      await _db
          .into(t)
          .insert(
            DevotionalReadsCompanion.insert(
              id: _uuid.v4(),
              dayKey: dayKey,
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else if (row.deletedAt != null) {
      await (_db.update(t)..where((d) => d.id.equals(row.id))).write(
        DevotionalReadsCompanion(
          updatedAt: Value(now),
          deletedAt: const Value(null),
        ),
      );
    }
  });

  Stream<bool> watchDevotionalRead(String dayKey) =>
      (_db.select(_db.devotionalReads)
            ..where((d) => d.dayKey.equals(dayKey) & d.deletedAt.isNull()))
          .watch()
          .map((rows) => rows.isNotEmpty);

  // ---------- Diário de oração (só no aparelho) ----------

  /// Cria um pedido e devolve o id.
  Future<String> addPrayer(String title, String body) async {
    final id = _uuid.v4();
    final now = _now;
    await _db
        .into(_db.prayerRequests)
        .insert(
          PrayerRequestsCompanion.insert(
            id: id,
            title: title,
            body: body,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> _writePrayer(String id, PrayerRequestsCompanion c) =>
      (_db.update(_db.prayerRequests)
            ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
          .write(c.copyWith(updatedAt: Value(_now)));

  /// Muda o título e/ou o texto do pedido.
  Future<void> updatePrayer(String id, {String? title, String? body}) =>
      _writePrayer(
        id,
        PrayerRequestsCompanion(
          title: title == null ? const Value.absent() : Value(title),
          body: body == null ? const Value.absent() : Value(body),
        ),
      );

  /// "Deus respondeu": guarda a data e a nota (opcional).
  Future<void> markAnswered(String id, String? note) => _writePrayer(
    id,
    PrayerRequestsCompanion(answeredAt: Value(_now), answerNote: Value(note)),
  );

  /// Volta o pedido para "Orando".
  Future<void> unmarkAnswered(String id) => _writePrayer(
    id,
    const PrayerRequestsCompanion(
      answeredAt: Value(null),
      answerNote: Value(null),
    ),
  );

  /// Apaga (exclusão lógica: grava deleted_at).
  Future<void> deletePrayer(String id) =>
      _writePrayer(id, PrayerRequestsCompanion(deletedAt: Value(_now)));

  /// Pedidos não apagados, o mais recente primeiro.
  Stream<List<PrayerRow>> watchPrayers() =>
      (_db.select(_db.prayerRequests)
            ..where((p) => p.deletedAt.isNull())
            ..orderBy([
              (p) => OrderingTerm.desc(p.createdAt),
              (p) => OrderingTerm.desc(p.id),
            ]))
          .watch();

  // ---------- Planos de leitura ----------

  /// Começa o plano [planId] em [startDay]. Se já houver uma inscrição ativa
  /// do mesmo plano, devolve o id dela.
  Future<String> startPlan(String planId, String startDay) =>
      _db.transaction(() async {
        final t = _db.planEnrollments;
        final active =
            (await (_db.select(t)..where(
                      (e) => e.planId.equals(planId) & e.deletedAt.isNull(),
                    ))
                    .get())
                .firstOrNull;
        if (active != null) return active.id;
        final id = _uuid.v4();
        final now = _now;
        await _db
            .into(t)
            .insert(
              PlanEnrollmentsCompanion.insert(
                id: id,
                planId: planId,
                startDay: startDay,
                createdAt: now,
                updatedAt: now,
              ),
            );
        return id;
      });

  /// Sai do plano (exclusão lógica; os capítulos lidos continuam lidos).
  Future<void> leavePlan(String enrollmentId) async {
    final now = _now;
    await (_db.update(
      _db.planEnrollments,
    )..where((e) => e.id.equals(enrollmentId) & e.deletedAt.isNull())).write(
      PlanEnrollmentsCompanion(updatedAt: Value(now), deletedAt: Value(now)),
    );
  }

  /// Inscrições ativas, a mais recente primeiro.
  Stream<List<PlanEnrollmentRow>> watchActiveEnrollments() =>
      (_db.select(_db.planEnrollments)
            ..where((e) => e.deletedAt.isNull())
            ..orderBy([
              (e) => OrderingTerm.desc(e.createdAt),
              (e) => OrderingTerm.desc(e.startDay),
            ]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                (id: r.id, planId: r.planId, startDay: r.startDay),
            ],
          );

  /// Marca ou desmarca o dia [day] da inscrição (idempotente).
  Future<void> setPlanDayDone(String enrollmentId, int day, bool done) =>
      _db.transaction(() async {
        final t = _db.planDayCompletions;
        final row =
            (await (_db.select(t)..where(
                      (c) =>
                          c.enrollmentId.equals(enrollmentId) &
                          c.day.equals(day),
                    ))
                    .get())
                .firstOrNull;
        final isDone = row != null && row.deletedAt == null;
        if (isDone == done) return;
        final now = _now;
        if (row == null) {
          await _db
              .into(t)
              .insert(
                PlanDayCompletionsCompanion.insert(
                  id: _uuid.v4(),
                  enrollmentId: enrollmentId,
                  day: day,
                  createdAt: now,
                  updatedAt: now,
                ),
              );
        } else {
          await (_db.update(t)..where((c) => c.id.equals(row.id))).write(
            PlanDayCompletionsCompanion(
              updatedAt: Value(now),
              deletedAt: Value(done ? null : now),
            ),
          );
        }
      });

  Stream<Set<int>> watchPlanDaysDone(String enrollmentId) =>
      (_db.select(_db.planDayCompletions)..where(
            (c) => c.enrollmentId.equals(enrollmentId) & c.deletedAt.isNull(),
          ))
          .watch()
          .map((rows) => {for (final r in rows) r.day});

  // ---------- Conquistas ----------

  /// Libera a conquista. Devolve true só na primeira vez.
  Future<bool> unlockAchievement(String code) async {
    return _db.transaction(() async {
      final t = _db.achievements;
      final existing = await (_db.select(
        t,
      )..where((a) => a.code.equals(code))).getSingleOrNull();
      if (existing != null) return false;
      await _db
          .into(t)
          .insert(AchievementsCompanion.insert(code: code, unlockedAt: _now));
      return true;
    });
  }

  Stream<Map<String, DateTime>> watchAchievements() => _db
      .select(_db.achievements)
      .watch()
      .map(
        (rows) => {
          for (final r in rows)
            r.code: DateTime.fromMillisecondsSinceEpoch(
              r.unlockedAt,
              isUtc: true,
            ),
        },
      );

  // ---------- Listas ----------

  Stream<List<MarkEntry>> watchMarks(MarkKind kind) {
    DateTime at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    switch (kind) {
      case MarkKind.highlight:
        final t = _db.highlights;
        return (_db.select(t)
              ..where((h) => h.deletedAt.isNull())
              ..orderBy([(h) => OrderingTerm.desc(h.updatedAt)]))
            .watch()
            .map(
              (rows) => [
                for (final r in rows)
                  MarkEntry(
                    ref: (book: r.book, chapter: r.chapter, verse: r.verse),
                    color: r.color,
                    updatedAt: at(r.updatedAt),
                  ),
              ],
            );
      case MarkKind.note:
        final t = _db.notes;
        return (_db.select(t)
              ..where((n) => n.deletedAt.isNull())
              ..orderBy([(n) => OrderingTerm.desc(n.updatedAt)]))
            .watch()
            .map(
              (rows) => [
                for (final r in rows)
                  MarkEntry(
                    ref: (book: r.book, chapter: r.chapter, verse: r.verse),
                    note: r.body,
                    updatedAt: at(r.updatedAt),
                  ),
              ],
            );
      case MarkKind.favorite:
        final t = _db.favorites;
        return (_db.select(t)
              ..where((f) => f.deletedAt.isNull())
              ..orderBy([(f) => OrderingTerm.desc(f.updatedAt)]))
            .watch()
            .map(
              (rows) => [
                for (final r in rows)
                  MarkEntry(
                    ref: (book: r.book, chapter: r.chapter, verse: r.verse),
                    updatedAt: at(r.updatedAt),
                  ),
              ],
            );
    }
  }
}

/// Abre `user.sqlite` na pasta de suporte do app (incluída no Backup automático).
final userDatabaseProvider = FutureProvider<UserDatabase>((ref) async {
  final dir = await getApplicationSupportDirectory();
  final db = UserDatabase.open(File('${dir.path}/user.sqlite'));
  ref.onDispose(db.close);
  return db;
});

final userDataRepositoryProvider = FutureProvider<UserDataRepository>(
  (ref) async => UserDataRepository(
    await ref.watch(userDatabaseProvider.future),
    ref.watch(clockProvider),
  ),
);
