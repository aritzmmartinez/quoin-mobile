class UnlockPrompt {
  const UnlockPrompt({
    required this.title,
    required this.hint,
    required this.reason,
    required this.cancel,
  });

  final String title;
  final String hint;
  final String reason;
  final String cancel;
}
