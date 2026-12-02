String formatVnd(num value) {
  final rounded = value.round();
  final grouped = rounded
      .abs()
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '${rounded < 0 ? '-' : ''}$grouped VNĐ';
}
