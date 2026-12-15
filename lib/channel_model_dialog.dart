import 'package:flutter/material.dart';

import 'model_reasoning.dart';

typedef ChannelModel = ({String id, bool enabled, List<String>? levels});

class ChannelModelDialog extends StatefulWidget {
  const ChannelModelDialog({super.key, required this.models, this.initial});

  final List<String> models;
  final ChannelModel? initial;

  @override
  State<ChannelModelDialog> createState() => _ChannelModelDialogState();
}

class _ChannelModelDialogState extends State<ChannelModelDialog> {
  late final model = TextEditingController(text: widget.initial?.id);
  late final levels = TextEditingController(
    text: (widget.initial?.levels ?? recommendations).join(', '),
  );
  late bool enabled = widget.initial?.enabled ?? true;
  late bool customized = widget.initial?.levels != null;
  String? modelError;
  String? levelError;

  List<String> get recommendations =>
      recommendedReasoningLevels(model.text.trim());

  List<String> get values => levels.text
      .split(RegExp(r'[,，\n]'))
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList();

  @override
  void dispose() {
    model.dispose();
    levels.dispose();
    super.dispose();
  }

  void setLevels(List<String> next) {
    setState(() {
      levels.text = next.join(', ');
      customized = true;
      levelError = null;
    });
  }

  void save() {
    final id = model.text.trim();
    final entries = values;
    if (id.isEmpty ||
        (id != widget.initial?.id && widget.models.contains(id))) {
      setState(() => modelError = id.isEmpty ? '请输入模型 ID' : '该渠道已包含此模型');
      return;
    }
    if (enabled && entries.isEmpty) {
      setState(() => levelError = '请添加推理等级，或关闭推理强度');
      return;
    }
    final ChannelModel result = (
      id: id,
      enabled: enabled,
      levels: customized || !enabled
          ? (entries.isEmpty ? recommendations : entries)
          : null,
    );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final selected = values;
    final suggestions = {
      ...recommendations,
      ...reasoningLabels.keys,
      ...selected,
    };
    return AlertDialog(
      title: Text(widget.initial == null ? '添加模型' : '编辑模型'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const ValueKey('model-id'),
                autofocus: true,
                controller: model,
                decoration: InputDecoration(
                  labelText: '模型 ID',
                  errorText: modelError,
                ),
                onChanged: (_) => setState(() {
                  modelError = null;
                  if (!customized) levels.text = recommendations.join(', ');
                }),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('启用推理强度'),
                value: enabled,
                onChanged: (value) => setState(() => enabled = value),
              ),
              if (enabled) ...[
                TextField(
                  key: const ValueKey('model-levels'),
                  controller: levels,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: '推理等级',
                    helperText: '用逗号或换行分隔，首项为初始值。default 表示由上游决定。',
                    helperMaxLines: 2,
                    errorText: levelError,
                  ),
                  onChanged: (_) => setState(() {
                    customized = true;
                    levelError = null;
                  }),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final value in suggestions)
                      FilterChip(
                        label: Text(
                          reasoningLabel(model.text, value),
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: selected.contains(value),
                        onSelected: (include) => setLevels(
                          include
                              ? [...selected, value]
                              : selected.where((id) => id != value).toList(),
                        ),
                      ),
                  ],
                ),
                TextButton(
                  onPressed: () => setLevels(recommendations),
                  child: const Text('恢复推荐等级'),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: save, child: const Text('确定')),
      ],
    );
  }
}
