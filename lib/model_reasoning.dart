/// Reasoning controls understood by common OpenAI-compatible upstreams.
///
/// Channel-specific lists can override these recommendations.
class ReasoningOption {
  const ReasoningOption(this.id, this.label);
  final String id;
  final String label;
}

enum ReasoningVendor {
  openAi,
  claude,
  gemini,
  deepSeek,
  grok,
  glm,
  kimi,
  minimax,
  unknown,
}

ReasoningVendor reasoningVendorForModel(String model) {
  final value = model.toLowerCase();
  if (value.contains('claude')) return ReasoningVendor.claude;
  if (value.contains('gemini') || value.contains('gemi')) {
    return ReasoningVendor.gemini;
  }
  if (value.contains('deepseek') ||
      value.contains('deep-seek') ||
      value.contains('r1')) {
    return ReasoningVendor.deepSeek;
  }
  if (value.contains('grok') || value.contains('xai')) {
    return ReasoningVendor.grok;
  }
  if (value.contains('glm') ||
      value.contains('chatglm') ||
      value.contains('zhipu')) {
    return ReasoningVendor.glm;
  }
  if (value.contains('kimi') || value.contains('moonshot')) {
    return ReasoningVendor.kimi;
  }
  if (value.contains('minimax') || value.contains('mini-max')) {
    return ReasoningVendor.minimax;
  }
  if (value.contains('gpt') ||
      value.contains('openai') ||
      value.startsWith('o1') ||
      value.startsWith('o3') ||
      value.startsWith('o4')) {
    return ReasoningVendor.openAi;
  }
  return ReasoningVendor.unknown;
}

const reasoningLabels = {
  'default': '默认 (default)',
  'minimal': '极低 (minimal)',
  'low': '低 (low)',
  'medium': '中 (medium)',
  'high': '高 (high)',
  'xhigh': '极高 (xhigh)',
  'max': '最大 (max)',
};

List<String> recommendedReasoningLevels(
  String model,
) => switch (reasoningVendorForModel(model)) {
  ReasoningVendor.unknown => const ['default'],
  ReasoningVendor.openAi => const ['low', 'medium', 'high', 'xhigh', 'max'],
  ReasoningVendor.grok => const ['default', 'minimal', 'low', 'medium', 'high'],
  ReasoningVendor.deepSeek => const ['default', 'low', 'medium', 'high', 'max'],
  _ => const ['default', 'low', 'medium', 'high'],
};

List<ReasoningOption> reasoningOptionsForModel(
  String model, {
  List<String>? levels,
}) => [
  for (final id in levels ?? recommendedReasoningLevels(model))
    ReasoningOption(id, reasoningLabel(model, id)),
];

String reasoningLabel(String model, String id) {
  if (id == 'low' && reasoningVendorForModel(model) == ReasoningVendor.openAi) {
    return '轻度 (low)';
  }
  return reasoningLabels[id] ?? '自定义 ($id)';
}

bool hasKnownReasoningFormat(String model) =>
    reasoningVendorForModel(model) != ReasoningVendor.unknown;

int _budgetFor(String intensity) => switch (intensity) {
  'low' => 2048,
  'medium' => 8192,
  'high' => 16384,
  'xhigh' => 32768,
  'max' => 65536,
  'minimal' => 1024,
  _ => 0,
};

/// Adds the vendor-specific reasoning field to a chat-completions body.
Map<String, dynamic> applyReasoning(
  Map<String, dynamic> body,
  String model,
  String intensity,
) {
  intensity = intensity.trim();
  if (intensity.isEmpty || intensity == 'default') {
    return body;
  }
  final vendor = reasoningVendorForModel(model);
  if (vendor == ReasoningVendor.unknown || _budgetFor(intensity) == 0) {
    // Relay models may expose additional effort values. Explicit custom
    // values use reasoning_effort; known budgets keep the vendor format.
    body['reasoning_effort'] = intensity;
    return body;
  }
  switch (vendor) {
    case ReasoningVendor.claude:
      body['thinking'] = {
        'type': 'enabled',
        'budget_tokens': _budgetFor(intensity),
      };
    case ReasoningVendor.gemini:
      body['thinking_config'] = {'thinking_budget': _budgetFor(intensity)};
    case ReasoningVendor.openAi:
    case ReasoningVendor.grok:
    case ReasoningVendor.deepSeek:
    case ReasoningVendor.glm:
    case ReasoningVendor.kimi:
    case ReasoningVendor.minimax:
      body['reasoning_effort'] = intensity;
    case ReasoningVendor.unknown:
      break;
  }
  return body;
}
