class ErpStatus {
  const ErpStatus({required this.ok, required this.firmName, this.message});

  final bool ok;
  final String firmName;
  final String? message;
}
