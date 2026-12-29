import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../configs/onnx_models.dart';
import '../i18n/i18n.dart';
import '../screens/components/images.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';

const _purple = Color(0xFF8B5CF6);
const _green = Color(0xFF10B981);
const _sky = Color(0xFF0EA5E9);

Future<String?> _input(BuildContext context, String title, String value, {String? hint}) {
  final controller = TextEditingController(text: value);
  return showDialog<String>(
    context: context,
    builder: (ctx) {
      final c = ctx.c;
      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(helperText: hint, helperMaxLines: 3),
          onSubmitted: (text) => Navigator.of(ctx).pop(text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(t('取消'), style: TextStyle(color: c.sub)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(t('確定'), style: TextStyle(color: c.blue, fontWeight: FontWeight.w600)),
          ),
        ],
      );
    },
  );
}

/// 下载、导入和选择模型。
class OnnxModelsPage extends StatefulWidget {
  const OnnxModelsPage({super.key});

  @override
  State<OnnxModelsPage> createState() => _OnnxModelsPageState();
}

class _OnnxModelsPageState extends State<OnnxModelsPage> {
  OnnxState? _state;
  Object? _error;
  Timer? _timer;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final state = await loadOnnxState();
      // 还没选过模型时，刚装好的直接选中，不用再点一次。
      final before = _state?.models.map((model) => model.id).toSet();
      if (before != null && onnxModelId.isEmpty) {
        final added = state.models.where((model) => !before.contains(model.id));
        if (added.isNotEmpty) await selectOnnxModel(added.first);
      }
      if (!mounted) return;
      setState(() {
        _state = state;
        _error = null;
      });
      final running = state.catalog.any((item) => item.running);
      if (!running) {
        _timer?.cancel();
        _timer = null;
      } else {
        _timer ??= Timer.periodic(const Duration(milliseconds: 500), (_) => _refresh());
      }
    } catch (err) {
      _timer?.cancel();
      _timer = null;
      if (mounted) setState(() => _error = err);
    }
  }

  Future<bool> _run(String cmd, [Map<String, dynamic> args = const {}]) async {
    var ok = true;
    try {
      await onnxCall(cmd, args);
    } catch (err) {
      ok = false;
      if (mounted) showToast(context, errorText(err));
    }
    await _refresh();
    return ok;
  }

  Future<void> _import() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      dialogTitle: onnxText('import'),
    );
    final paths = [for (final file in picked?.files ?? const <PlatformFile>[]) if (file.path != null) file.path!];
    if (paths.isEmpty || !mounted) return;
    setState(() => _importing = true);
    final ok = await _run('import', {'paths': paths, 'name': ''});
    if (Platform.isAndroid || Platform.isIOS) {
      // 手机上选文件会先复制一份到缓存目录，模型很大，用完就删。
      await FilePicker.platform.clearTemporaryFiles();
    }
    if (!mounted) return;
    setState(() => _importing = false);
    if (ok) showToast(context, onnxText('imported'));
  }

  Future<void> _select(OnnxModel? model) async {
    await selectOnnxModel(model);
    if (mounted) setState(() {});
  }

  Future<void> _more(OnnxModel model) async {
    final action = await showChoiceSheet<String>(
      context,
      title: model.name,
      items: [
        for (final key in const ['params', 'rename', 'delete']) (key, onnxText(key)),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'params':
        await Navigator.of(context).push(MaterialPageRoute(builder: (context) => OnnxParamsPage(model: model)));
        await _refresh();
      case 'rename':
        final name = await _input(context, onnxText('rename'), model.name);
        if (name != null) await _run('rename', {'id': model.id, 'name': name});
      case 'delete':
        final ok = await confirmSheet(
          context,
          onnxText('delete_ask', {'name': model.name}),
          ok: onnxText('delete'),
          danger: true,
        );
        if (ok && await _run('delete', {'id': model.id}) && model.id == onnxModelId) await _select(null);
    }
  }

  Future<void> _editPrefix() async {
    final value = await _input(
      context,
      onnxText('prefix'),
      _state?.prefix ?? '',
      hint: onnxText('prefix_hint'),
    );
    if (value != null) await _run('prefix', {'value': value});
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final Widget body;
    if (state != null) {
      body = _list(state);
    } else if (_error != null) {
      body = ErrorView(text: errorText(_error!), onRetry: _refresh);
    } else {
      body = const Center(child: CircularProgressIndicator());
    }
    return SubPage(title: onnxText('title'), body: body);
  }

  Widget _list(OnnxState state) {
    final catalog = state.catalog.where((item) => !item.installed).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(14, 4, 14, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        GroupLabel(onnxText('installed')),
        CardGroup(children: [
          for (final model in state.models) _model(model),
          RowCard(
            icon: Ionicons.folder_open_outline,
            color: _sky,
            label: onnxText(_importing ? 'importing' : 'import'),
            sub: onnxText('import_hint'),
            trailing: _importing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : null,
            onTap: _importing ? null : _import,
          ),
        ]),
        if (catalog.isNotEmpty) ...[
          GroupLabel(onnxText('builtin')),
          CardGroup(children: [for (final item in catalog) _catalog(item)]),
        ],
        const SizedBox(height: 18),
        CardGroup(children: [
          RowCard(
            icon: Ionicons.link_outline,
            color: _green,
            label: onnxText('prefix'),
            sub: state.prefix,
            onTap: _editPrefix,
          ),
        ]),
      ],
    );
  }

  Widget _model(OnnxModel model) {
    final c = context.c;
    final selected = model.id == onnxModelId;
    return RowCard(
      icon: selected ? Ionicons.checkmark : Ionicons.cube_outline,
      color: selected ? c.blue : _purple,
      label: model.name,
      sub: [
        onnxKind(model.kind),
        if (model.isUpscale) '${model.native}×',
        onnxSize(model.size),
        if (model.license.isNotEmpty) onnxLicense(model.license),
      ].join(' · '),
      trailing: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _more(model),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(Ionicons.ellipsis_horizontal, size: 20, color: c.iconMute),
        ),
      ),
      onTap: () => _select(model),
    );
  }

  Widget _catalog(OnnxCatalogItem item) {
    final c = context.c;
    final started = item.running || item.done > 0;
    final action = item.stopping
        ? 'stopping'
        : item.running
            ? 'cancel'
            : started
                ? 'resume'
                : 'download';
    return Container(
      color: c.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowCard(
            icon: Ionicons.cloud_download_outline,
            color: _purple,
            label: item.name,
            sub: '${onnxKind(item.kind)} · ${onnxSize(item.size)} · ${onnxLicense(item.license)}\n${item.repo}',
            trailing: Pill(
              onnxText(action),
              kind: item.running ? PillKind.normal : PillKind.primary,
              onTap: item.stopping
                  ? null
                  : () => _run(item.running ? 'cancel' : 'download', {'id': item.id}),
            ),
          ),
          if (started)
            Padding(
              padding: const EdgeInsets.fromLTRB(63, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      color: c.blue,
                      backgroundColor: c.card2,
                      value: item.size == 0 ? null : (item.done / item.size).clamp(0.0, 1.0),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${onnxSize(item.done)} / ${onnxSize(item.size)}',
                          style: TextStyle(fontSize: 12, color: c.mute),
                        ),
                      ),
                      if (!item.running)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _run('discard', {'id': item.id}),
                          child: Text(
                            onnxText('discard'),
                            style: const TextStyle(fontSize: 12, color: MC.danger),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          if (item.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(63, 0, 16, 12),
              child: Text(item.error, style: const TextStyle(fontSize: 12, color: MC.danger)),
            ),
        ],
      ),
    );
  }
}

/// 一个模型的参数，改完立即保存。
class OnnxParamsPage extends StatefulWidget {
  final OnnxModel model;

  const OnnxParamsPage({required this.model, super.key});

  @override
  State<OnnxParamsPage> createState() => _OnnxParamsPageState();
}

class _OnnxParamsPageState extends State<OnnxParamsPage> {
  late OnnxModel _model = widget.model;

  Map<String, dynamic> get _params => _model.params;

  Future<void> _send(String cmd, Map<String, dynamic> args) async {
    try {
      await onnxCall(cmd, {'id': _model.id, ...args});
      if (_model.id == onnxModelId) imageProcessChanged();
    } catch (err) {
      if (mounted) showToast(context, errorText(err));
    }
    try {
      // 以保存后的值为准，超出范围的输入会被修正。
      final saved = (await loadOnnxState()).find(_model.id);
      if (mounted && saved != null) setState(() => _model = saved);
    } catch (_) {}
  }

  void _set(String key, dynamic value) {
    setState(() => _params[key] = value);
    _send('params', {'params': _params});
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: _model.name,
      body: ListView(
        padding: EdgeInsets.fromLTRB(14, 12, 14, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          CardGroup(children: [
            if (_model.isUpscale) ...[
              _factor(),
              if (!_model.fixed)
                _choice(Ionicons.grid_outline, 'tile', 'tile_hint', const [0, 128, 192, 256, 384, 512]),
              _toggle(Ionicons.contrast_outline, 'signed', 'signed_hint'),
            ] else ...[
              _choice(Ionicons.resize_outline, 'size', 'size_hint', const [384, 512, 576, 640, 768, 896, 1024]),
              _toggle(Ionicons.contrast_outline, 'keep_luma', 'keep_luma_hint'),
              _toggle(Ionicons.color_palette_outline, 'skip_color', null),
              if (_model.hasSam) _toggle(Ionicons.scan_outline, 'sam', 'sam_hint'),
            ],
          ]),
          const SizedBox(height: 18),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.refresh_outline,
              color: _sky,
              label: onnxText('reset'),
              chevron: false,
              onTap: () => _send('reset', const {}),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _factor() {
    final c = context.c;
    final value = (_params['factor'] as num).toDouble().clamp(1.0, 5.0);
    return Container(
      color: c.card,
      child: Column(
        children: [
          RowCard(
            icon: Ionicons.expand_outline,
            color: _purple,
            label: onnxText('factor'),
            sub: onnxText('native', {'n': '${_model.native}'}),
            value: '${value.toStringAsFixed(1)}×',
            chevron: false,
          ),
          Slider(
            min: 1,
            max: 5,
            divisions: 40,
            value: value,
            label: value.toStringAsFixed(1),
            onChanged: (next) => setState(() => _params['factor'] = next),
            onChangeEnd: (next) => _set('factor', double.parse(next.toStringAsFixed(1))),
          ),
        ],
      ),
    );
  }

  Widget _choice(IconData icon, String key, String hint, List<int> values) {
    final current = (_params[key] as num).toInt();
    String label(int value) => value == 0 ? onnxText('tile_off') : '$value';
    return RowCard(
      icon: icon,
      color: _green,
      label: onnxText(key),
      sub: onnxText(hint),
      value: label(current),
      onTap: () async {
        final picked = await showChoiceSheet<int>(
          context,
          title: onnxText(key),
          items: [for (final value in {...values, current}.toList()..sort()) (value, label(value))],
          selected: current,
        );
        if (picked != null && mounted) _set(key, picked);
      },
    );
  }

  Widget _toggle(IconData icon, String key, String? hint) {
    final value = _params[key] == true;
    return RowCard(
      icon: icon,
      color: _purple,
      label: onnxText(key),
      sub: hint == null ? null : onnxText(hint),
      trailing: Switch(value: value, onChanged: (next) => _set(key, next)),
      onTap: () => _set(key, !value),
    );
  }
}
