import 'dart:math';

import 'package:auto_size_text/src/group_font_sizes.dart';
import 'package:flutter_test/flutter_test.dart';

double _minimumOf(Iterable<double> sizes) => sizes.fold(double.infinity, min);

void main() {
  group('GroupFontSizes', () {
    late GroupFontSizes<String> sizes;

    setUp(() {
      sizes = GroupFontSizes<String>();
    });

    test('is infinity with no members', () {
      expect(sizes.fontSize, double.infinity);
      expect(sizes.members, isEmpty);
    });

    test('stays infinity after members are added without a size', () {
      sizes
        ..add('a')
        ..add('b');

      expect(sizes.fontSize, double.infinity);
      expect(sizes.members, ['a', 'b']);
    });

    group('update', () {
      test('to the first size changes fontSize to it', () {
        sizes.add('a');

        expect(sizes.update('a', 20), isTrue);
        expect(sizes.fontSize, 20);
      });

      test('below the minimum changes fontSize to it', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 20);

        expect(sizes.update('b', 15), isTrue);
        expect(sizes.fontSize, 15);
      });

      test('to the minimum from another member leaves fontSize unchanged', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 15);

        expect(sizes.update('b', 15), isFalse);
        expect(sizes.fontSize, 15);
      });

      test('of the minimum member to the same size leaves fontSize unchanged',
          () {
        sizes
          ..add('a')
          ..update('a', 15);

        expect(sizes.update('a', 15), isFalse);
        expect(sizes.fontSize, 15);
      });

      test('raising the minimum member moves fontSize to the next smallest',
          () {
        sizes
          ..add('a')
          ..add('b')
          ..add('c')
          ..update('a', 12)
          ..update('b', 18)
          ..update('c', 16);

        expect(sizes.update('a', 30), isTrue);
        expect(sizes.fontSize, 16);
      });

      test('raising the minimum member above every other moves fontSize up',
          () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18);

        expect(sizes.update('a', 20), isTrue);
        expect(sizes.fontSize, 18);
      });

      test(
          'raising the minimum member while another shares the minimum leaves '
          'fontSize unchanged', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 12);

        expect(sizes.update('a', 20), isFalse);
        expect(sizes.fontSize, 12);
      });

      test('raising the only member follows it', () {
        sizes
          ..add('a')
          ..update('a', 12);

        expect(sizes.update('a', 20), isTrue);
        expect(sizes.fontSize, 20);
      });

      test('raising the minimum member past a member without a size', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12);

        expect(sizes.update('a', 20), isTrue);
        expect(sizes.fontSize, 20);
      });

      test('raising a member above the minimum leaves fontSize unchanged', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18);

        expect(sizes.update('b', 30), isFalse);
        expect(sizes.fontSize, 12);
      });

      test(
          'lowering a member that stays above the minimum leaves fontSize '
          'unchanged, and the lower size counts once the minimum rises', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18);

        expect(sizes.update('b', 14), isFalse);
        expect(sizes.fontSize, 12);
        expect(sizes.update('a', 20), isTrue);
        expect(sizes.fontSize, 14);
      });
    });

    group('remove', () {
      test('of the minimum member moves fontSize to the next smallest', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18);

        expect(sizes.remove('a'), isTrue);
        expect(sizes.fontSize, 18);
        expect(sizes.members, ['b']);
      });

      test('of another member leaves fontSize unchanged', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18);

        expect(sizes.remove('b'), isFalse);
        expect(sizes.fontSize, 12);
        expect(sizes.members, ['a']);
      });

      test('of a member sharing the minimum leaves fontSize unchanged', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 12);

        expect(sizes.remove('a'), isFalse);
        expect(sizes.fontSize, 12);
      });

      test('of a member without a size leaves fontSize unchanged', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12);

        expect(sizes.remove('b'), isFalse);
        expect(sizes.fontSize, 12);
        expect(sizes.members, ['a']);
      });

      test('of the last member returns fontSize to infinity', () {
        sizes
          ..add('a')
          ..update('a', 12);

        expect(sizes.remove('a'), isTrue);
        expect(sizes.fontSize, double.infinity);
        expect(sizes.members, isEmpty);
      });

      test('of the last member without a size reports no change', () {
        sizes.add('a');

        expect(sizes.remove('a'), isFalse);
        expect(sizes.fontSize, double.infinity);
        expect(sizes.members, isEmpty);
      });
    });

    group('fontSizeFor', () {
      test('of the only member is the size asked about', () {
        sizes
          ..add('a')
          ..update('a', 12);

        expect(sizes.fontSizeFor('a', 20), 20);
        expect(sizes.fontSizeFor('a', 10), 10);
      });

      test('is the smallest of the size and the other members\' sizes', () {
        sizes
          ..add('a')
          ..add('b')
          ..add('c')
          ..update('b', 18)
          ..update('c', 16);

        expect(sizes.fontSizeFor('a', 20), 16);
        expect(sizes.fontSizeFor('a', 14), 14);
      });

      test('ignores the size the member recorded before', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18);

        expect(sizes.fontSizeFor('a', 20), 18);
      });

      test('ignores members without a size', () {
        sizes
          ..add('a')
          ..add('b');

        expect(sizes.fontSizeFor('a', 20), 20);
      });

      test('records nothing', () {
        sizes
          ..add('a')
          ..add('b')
          ..update('a', 12)
          ..update('b', 18)
          ..fontSizeFor('a', 8)
          ..fontSizeFor('b', 8);

        expect(sizes.fontSize, 12);
        expect(sizes.update('b', 30), isFalse);
        expect(sizes.update('a', 20), isTrue);
        expect(sizes.fontSize, 20);
      });

      test('predicts fontSize after the update over 2,000 random updates', () {
        final random = Random(7);
        const candidateSizes = [8.0, 10.0, 12.0, 12.0, 14.0, 20.0];
        final sizes = GroupFontSizes<int>();
        for (var member = 0; member < 4; member++) {
          sizes.add(member);
        }

        for (var operation = 0; operation < 2000; operation++) {
          final member = random.nextInt(4);
          final size = random.nextInt(10) == 0
              ? double.infinity
              : candidateSizes[random.nextInt(candidateSizes.length)];

          final predicted = sizes.fontSizeFor(member, size);
          sizes.update(member, size);

          expect(
            sizes.fontSize,
            predicted,
            reason: 'operation $operation: update $member to $size',
          );
        }
      });
    });

    group('members', () {
      test('keep registration order regardless of update order', () {
        sizes
          ..add('a')
          ..add('b')
          ..add('c')
          ..update('c', 10)
          ..update('a', 30)
          ..update('b', 20);

        expect(sizes.members, ['a', 'b', 'c']);
      });

      test('move to the end when removed and added again', () {
        sizes
          ..add('a')
          ..add('b')
          ..add('c')
          ..remove('a')
          ..add('a');

        expect(sizes.members, ['b', 'c', 'a']);
      });
    });

    test(
        'fontSize stays the minimum of the reported sizes over 2,000 random '
        'operations', () {
      final random = Random(42);
      final expectedSizes = <int, double>{};
      const candidateSizes = [8.0, 10.0, 12.0, 12.0, 14.0, 20.0];
      var changedUpdates = 0;
      var unchangedUpdates = 0;
      var changedRemovals = 0;
      var unchangedRemovals = 0;

      final sizes = GroupFontSizes<int>();
      for (var operation = 0; operation < 2000; operation++) {
        final member = random.nextInt(6);
        final before = _minimumOf(expectedSizes.values);
        final String description;
        bool? changed;

        if (!expectedSizes.containsKey(member)) {
          description = 'add $member';
          sizes.add(member);
          expectedSizes[member] = double.infinity;
        } else if (random.nextInt(4) == 0) {
          description = 'remove $member';
          changed = sizes.remove(member);
          expectedSizes.remove(member);
          changed ? changedRemovals++ : unchangedRemovals++;
        } else {
          final size = random.nextInt(10) == 0
              ? double.infinity
              : candidateSizes[random.nextInt(candidateSizes.length)];
          description = 'update $member to $size';
          changed = sizes.update(member, size);
          expectedSizes[member] = size;
          changed ? changedUpdates++ : unchangedUpdates++;
        }

        final after = _minimumOf(expectedSizes.values);
        final reason = 'operation $operation: $description';
        expect(sizes.fontSize, after, reason: reason);
        expect(sizes.members, expectedSizes.keys, reason: reason);
        if (changed != null) {
          expect(changed, before != after, reason: reason);
        }
      }

      expect(changedUpdates, greaterThan(0));
      expect(unchangedUpdates, greaterThan(0));
      expect(changedRemovals, greaterThan(0));
      expect(unchangedRemovals, greaterThan(0));
    });
  });
}
