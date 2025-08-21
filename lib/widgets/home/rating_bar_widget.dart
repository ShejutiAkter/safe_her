import 'package:flutter/material.dart';

class StarRatingBar extends StatelessWidget {
  final int rating;
  final void Function(int) onRatingChanged;

  const StarRatingBar({
    super.key,
    required this.rating,
    required this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        return IconButton(
          icon: Icon(
            starIndex <= rating ? Icons.star : Icons.star_border,
            color: Colors.amber,
          ),
          onPressed: () => onRatingChanged(starIndex),
        );
      }),
    );
  }
}
