import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../services/engagement_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

/// Read-only stars, announced as "Rated 4 out of 5".
class DLStars extends StatelessWidget {
  final num rating;
  final double size;

  const DLStars({super.key, required this.rating, this.size = DevLinkTokens.iconSm});

  @override
  Widget build(BuildContext context) {
    final full = rating.round();
    return Semantics(
      label: trf('Rated {n} out of 5', {'n': rating is int ? rating : rating.toStringAsFixed(1)}),
      child: ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= full ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: i <= full ? context.dl.warning : context.cs.outline),
        ]),
      ),
    );
  }
}

/// Five tappable stars for choosing a rating.
class DLStarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int>? onChanged;

  const DLStarPicker({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(children: [
      for (var i = 1; i <= 5; i++)
        IconButton(
          tooltip: i == 1 ? '1 star' : '$i stars',
          isSelected: i <= value,
          onPressed: onChanged == null ? null : () => onChanged!(i),
          icon: Icon(Icons.star_outline_rounded, color: context.cs.outline),
          selectedIcon: Icon(Icons.star_rounded, color: context.dl.warning),
        ),
    ]);
  }
}

/// Average and count, or "New on DevLink" before the first visible review.
class DLRatingSummary extends StatelessWidget {
  final Map<String, dynamic>? reviews;

  const DLRatingSummary({super.key, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final average = reviews?['average'] as num?;
    final count = reviews?['count'] as int? ?? 0;
    if (average == null || count == 0) {
      return DLStatusChip(label: tr('New on DevLink'), icon: Icons.auto_awesome_outlined, kind: DLChipKind.neutral);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      DLStars(rating: average),
      const SizedBox(width: DevLinkTokens.spaceSm),
      Text(ratingLabel(average, count), style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
    ]);
  }
}

/// One review: stars, who wrote it and when, the comment and, on profiles, the engagement's outcome.
class DLReviewTile extends StatelessWidget {
  final Map<String, dynamic> review;
  final String? heading;

  const DLReviewTile({super.key, required this.review, this.heading});

  @override
  Widget build(BuildContext context) {
    final met = review['criteriaMet'] as int?;
    final total = review['criteriaTotal'] as int?;
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (heading != null) ...[
            Text(heading!, style: context.tt.labelLarge),
            const SizedBox(height: DevLinkTokens.spaceXs),
          ],
          Wrap(
            spacing: DevLinkTokens.spaceSm,
            runSpacing: DevLinkTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DLStars(rating: review['rating'] as int? ?? 0),
              Text('${review['reviewerName'] ?? 'DevLink member'} · ${formatWhen(review['createdAt'] as String?, withTime: false)}', style: muted),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(review['comment'] as String? ?? '', textDirection: contentDirection(review['comment'] as String? ?? ''), style: context.tt.bodyMedium),
          if (met != null && total != null) ...[
            const SizedBox(height: DevLinkTokens.spaceXs),
            Text('${isolated('${review['projectTitle'] ?? ''}')} · ${criteriaMetLabel(met, total)}', style: muted),
          ],
        ],
      ),
    );
  }
}

/// A profile's reviews: the summary, then the newest reviews.
class DLProfileReviews extends StatelessWidget {
  final Map<String, dynamic>? reviews;

  const DLProfileReviews({super.key, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final list = ((reviews?['reviews'] as List?) ?? []).cast<Map<String, dynamic>>();
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Reviews'), style: context.tt.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceSm),
          DLRatingSummary(reviews: reviews),
          if (list.isEmpty) ...[
            const SizedBox(height: DevLinkTokens.spaceSm),
            Text(tr('Reviews appear after completed engagements, once both sides have reviewed.'),
                style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
          ],
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const DLDashedDivider(),
            DLReviewTile(review: list[i]),
          ],
        ],
      ),
    );
  }
}

/// The reviews block of a completed engagement: the caller's form while the window is open, then both reviews.
class DLEngagementReviews extends StatefulWidget {
  final int engagementId;
  final Map<String, dynamic> reviews;
  final String role;
  final String otherName;
  final VoidCallback onChanged;

  const DLEngagementReviews({
    super.key,
    required this.engagementId,
    required this.reviews,
    required this.role,
    required this.otherName,
    required this.onChanged,
  });

  @override
  State<DLEngagementReviews> createState() => _DLEngagementReviewsState();
}

class _DLEngagementReviewsState extends State<DLEngagementReviews> {
  static const _min = 10;
  static const _max = 1000;

  final _comment = TextEditingController();
  int _rating = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _comment.text.trim();
    if (_rating == 0) return setState(() => _error = tr('Choose a rating from 1 to 5.'));
    if (text.length < _min) return setState(() => _error = trf('Write a comment of {min}–{max} characters.', {'min': _min, 'max': _max}));
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await EngagementService.submitReview(widget.engagementId, rating: _rating, comment: text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!result.ok) return setState(() => _error = result.message);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reviews;
    final revealed = r['revealed'] == true;
    final fromCustomer = (r['fromCustomer'] as Map?)?.cast<String, dynamic>();
    final fromProgrammer = (r['fromProgrammer'] as Map?)?.cast<String, dynamic>();
    final muted = context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant);
    final closes = formatWhen(r['windowEndsAt'] as String?, withTime: false);
    final isParty = widget.role != 'admin';

    String status;
    if (revealed) {
      status = tr('Reviews are visible to both of you.');
    } else if (r['mineSubmitted'] == true) {
      status = trf('Your review shows once {name} reviews, or on {date}.', {'name': widget.otherName, 'date': closes});
    } else if (r['otherSubmitted'] == true) {
      status = trf('{name} has reviewed you. Add yours by {date} to see it; both show together.', {'name': widget.otherName, 'date': closes});
    } else if (isParty) {
      status = trf("Rate the engagement by {date}. Neither of you sees the other's review until both are in.", {'date': closes});
    } else {
      status = trf('Reviews stay hidden until both sides review or the window ends on {date}.', {'date': closes});
    }

    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(status, style: muted),
          if (r['canReview'] == true) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            Text(tr('Your rating'), style: context.tt.labelLarge),
            DLStarPicker(value: _rating, onChanged: _busy ? null : (v) => setState(() => _rating = v)),
            const SizedBox(height: DevLinkTokens.spaceSm),
            TextField(
              controller: _comment,
              enabled: !_busy,
              maxLength: _max,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: tr('Comment'),
                hintText: tr('What went well, and what could be better?'),
                errorText: _error,
              ),
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(onPressed: _busy ? null : _submit, child: Text(tr('Submit review'))),
            ),
          ],
          if (fromCustomer != null) ...[
            const DLDashedDivider(),
            DLReviewTile(review: fromCustomer, heading: widget.role == 'customer' ? tr('Your review') : tr('From the customer')),
          ],
          if (fromProgrammer != null) ...[
            const DLDashedDivider(),
            DLReviewTile(review: fromProgrammer, heading: widget.role == 'programmer' ? tr('Your review') : tr('From the programmer')),
          ],
        ],
      ),
    );
  }
}
