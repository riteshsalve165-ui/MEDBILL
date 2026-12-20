class Party {
  const Party({
    required this.id,
    required this.name,
    this.kind,
    this.phone,
    this.outstanding,
  });

  final String id;
  final String name;
  final String? kind;
  final String? phone;
  final double? outstanding;
}
