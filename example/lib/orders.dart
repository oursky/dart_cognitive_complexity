/// Scores 8, over the threshold of 5 in `analysis_options.yaml`, so
/// `dart analyze` reports it. The comments show where each point comes from.
String describeOrder(List<int> quantities, bool isMember) {
  var total = 0;
  // +1 for the loop.
  for (final quantity in quantities) {
    // +2: +1 for the `if`, and +1 because it is nested in the loop.
    if (quantity <= 0) {
      continue;
    }
    // +2 for the nested `if`, and +1 for the `&&`.
    if (isMember && quantity > 10) {
      total += quantity - 1;
    } else {
      // +1 for the `else`.
      total += quantity;
    }
  }
  // +1 for the `?:`.
  return total > 100 ? 'large' : 'small';
}

/// The same logic split in two. [describeOrderSimply] scores 1 and [_price]
/// scores 3, so neither goes over the threshold.
String describeOrderSimply(List<int> quantities, bool isMember) {
  final total = quantities.fold(
    0,
    (sum, quantity) => sum + _price(quantity, isMember),
  );
  return total > 100 ? 'large' : 'small';
}

int _price(int quantity, bool isMember) {
  if (quantity <= 0) return 0;
  if (isMember && quantity > 10) return quantity - 1;
  return quantity;
}
