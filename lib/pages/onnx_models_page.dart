import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../configs/image_upscale.dart';
import '../configs/onnx_models.dart';
import '../configs/spark_translate.dart';
import '../i18n/i18n.dart';
import '../screens/components/images.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';
import 'reader_settings_page.dart';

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

/// 输入或点选一个颜色，返回 `#RRGGBB`。
Future<String?> _pickColor(BuildContext context, String title, Color initial) {
  String hex(Color color) => '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  final controller = TextEditingController(text: hex(initial));
  var current = initial;
  const presets = [
    Colors.black,
    Color(0xFF303030),
    Color(0xFF9E9E9E),
    Color(0xFFEEEEEE),
    Colors.white,
    Color(0xFFFFF8E1),
    Color(0xFFF48FB1),
    Color(0xFFEF5350),
    Color(0xFFFFA726),
    Color(0xFF66BB6A),
    Color(0xFF42A5F5),
    Color(0xFFAB47BC),
  ];
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
      final c = ctx.c;
      return AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: current,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: c.hairline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(hintText: '#RRGGBB'),
                onChanged: (text) {
                  final color = translateHexColor(text.trim());
                  if (color != null) setState(() => current = color);
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in presets)
                    GestureDetector(
                      onTap: () => setState(() {
                        current = color;
                        controller.text = hex(color);
                      }),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: hex(color) == hex(current) ? c.blue : c.hairline,
                            width: hex(color) == hex(current) ? 2.5 : 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(t('取消'), style: TextStyle(color: c.sub)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(hex(current).toLowerCase()),
            child: Text(t('確定'), style: TextStyle(color: c.blue, fontWeight: FontWeight.w600)),
          ),
        ],
      );
    }),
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
  final _switching = <String>{};

  @override
  void initState() {
    super.initState();
    _refresh();
    syncSparkServerUrl();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh() async {
    try {
      await loadTranslateSettings();
      await syncSparkServerUrl();
      final state = await loadOnnxState();
      if (!mounted) return;
      setState(() {
        _state = state;
        _error = null;
      });
      final running = state.catalog.any((item) => item.running) ||
          state.models.any((model) => model.testing || model.waiting);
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

  Future<void> _import({required bool translate}) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      dialogTitle: onnxText(translate ? 'import_translate' : 'import'),
    );
    final paths = [for (final file in picked?.files ?? const <PlatformFile>[]) if (file.path != null) file.path!];
    if (paths.isEmpty || !mounted) return;
    setState(() => _importing = true);
    final ok = await _run(translate ? 'importTranslate' : 'import', {'paths': paths, 'name': ''});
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
    if (model != null) {
      await useOnnxProcessEngine();
    } else {
      await stopOnnxProcessEngine();
    }
    _redraw();
  }

  /// 选翻译接口，或者一个已安装的本地模型。组件没下载全时提示还缺哪些。
  Future<void> _selectTranslate(String mode, String model) async {
    if (!await _ensureTranslateReady(mode: mode, model: model)) return;
    await saveTranslateChoice(mode, model);
    _redraw();
  }

  Future<void> _more(OnnxModel model) async {
    final action = await showChoiceSheet<String>(
      context,
      title: model.name,
      items: [
        for (final key in [if (model.isProcess) 'params', 'rename', 'delete']) (key, onnxText(key)),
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
        if (!ok) return;
        if (await _run('delete', {'id': model.id}) && model.id == onnxModelId) await _select(null);
        if (model.id == imageTranslateModel) {
          await saveTranslateSetting('imageTranslateModel', '');
          _redraw();
        }
    }
  }

  Future<void> _chooseDevice(OnnxModel model) async {
    final detail = onnxGpuDetail(model);
    final gpu = await showChoiceSheet<bool>(
      context,
      title: onnxText('device'),
      selected: model.gpu,
      items: [
        (false, onnxGpu.isEmpty ? 'CPU  ${onnxText('gpu_none')}' : 'CPU'),
        if (onnxGpu.isNotEmpty) (true, 'GPU: $onnxGpu\n$detail'),
      ],
    );
    if (gpu == null || gpu == model.gpu || !mounted) return;
    setState(() => _switching.add(model.id));
    final ok = await _run('device', {'id': model.id, 'gpu': gpu});
    _switching.remove(model.id);
    if (ok) imageProcessChanged();
    _redraw();
  }

  Future<void> _editPrefix() async {
    final current = _state?.prefix ?? '';
    final kind = onnxPrefixKind(current);
    final choice = await showChoiceSheet<String>(
      context,
      title: onnxText('prefix'),
      selected: kind,
      items: [
        ('mirror', '${onnxText('prefix_mirror')}  $onnxMirrorPrefix'),
        ('source', '${onnxText('prefix_source')}  $onnxSourcePrefix'),
        ('custom', kind == 'custom' ? '${onnxText('prefix_custom')}  $current' : onnxText('prefix_custom')),
      ],
    );
    if (choice == null || !mounted) return;
    if (choice == 'mirror') {
      await _run('prefix', {'value': onnxMirrorPrefix});
      return;
    }
    if (choice == 'source') {
      await _run('prefix', {'value': onnxSourcePrefix});
      return;
    }
    final value = await _input(
      context,
      onnxText('prefix_custom'),
      kind == 'custom' ? current : '',
      hint: onnxText('prefix_hint'),
    );
    if (value != null) await _run('prefix', {'value': value});
  }

  Future<void> _pickSetting(String title, String current, List<(String, String)> options, String key) async {
    final picked = await showChoiceSheet<String>(context, title: title, items: options, selected: current);
    if (picked == null) return;
    await saveTranslateSetting(key, picked);
    _redraw();
  }

  Future<bool> _ensureTranslateReady({required String mode, required String model}) async {
    final online = mode == 'online';
    try {
      await onnxCall('translateMissing', {
        'source': imageTranslateSource,
        'target': imageTranslateTarget,
        'mode': mode,
        'model': model,
        'url': online && imageTranslateUrl.isEmpty ? 'https://local.check' : imageTranslateUrl,
        'apiModel': online && imageTranslateApiModel.isEmpty ? 'check' : imageTranslateApiModel,
        // 选方式时只检查下载。密钥可以选完再填，真正翻译时再检查。
        'key': 'check',
        'erase': imageTranslateErase,
      });
      return true;
    } catch (err) {
      if (!mounted) return false;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(onnxText('translate_need_title')),
          content: Text(errorText(err)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(t('確定'), style: TextStyle(color: ctx.c.blue, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
      return false;
    }
  }

  /// 选一个固定选项，或者自己选颜色。
  Future<void> _pickColorSetting(
    String key,
    String title,
    String customTitle,
    String current,
    List<(String, String)> options,
    Color initial,
  ) async {
    final picked = await showChoiceSheet<String>(
      context,
      title: title,
      items: options,
      selected: current.startsWith('#') ? 'custom' : current,
    );
    if (picked == null || !mounted) return;
    var value = picked;
    if (picked == 'custom') {
      final color = await _pickColor(context, customTitle, translateHexColor(current) ?? initial);
      if (color == null) return;
      value = color;
    }
    await saveTranslateSetting(key, value);
    _redraw();
  }

  Future<void> _editText(String title, String key, String value) async {
    final next = await _input(context, title, value);
    if (next == null) return;
    await saveTranslateSetting(key, next.trim());
    _redraw();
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
    final c = context.c;
    final process = state.models.where((model) => model.isProcess).toList();
    final translate = state.models.where((model) => model.isTranslate).toList();
    final catalog = state.catalog.where((item) => !item.installed).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(14, 4, 14, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        GroupLabel(onnxText('section_upscale')),
        SettingsTileCard(builder: (_) => imageUpscaleSettingTiles(context, _redraw)),
        GroupLabel(onnxText('section_process')),
        CardGroup(children: [
          _option(onnxText('process_none'), onnxModelId.isEmpty, () => _select(null)),
          for (final model in process) _model(model),
          for (final item in catalog)
            if (onnxIsProcessKind(item.kind)) _catalog(item),
          _importRow('import', 'import_hint', translate: false),
        ]),
        GroupLabel(onnxText('section_translate')),
        CardGroup(children: [
          _option(onnxText('translate_none'), !imageTranslate, () async {
            await saveTranslateChoice('local', '');
            _redraw();
          }),
          _online('online', 'mode_online'),
          _online('deepl', 'mode_deepl'),
          _online('google', 'mode_google'),
          _online('spark', 'mode_spark'),
          for (final model in translate)
            _option(
              onnxSlowName(model.id, model.kind, model.name),
              imageTranslateMode == 'local' && model.id == imageTranslateModel,
              () => _selectTranslate('local', model.id),
            ),
        ]),
        GroupLabel(onnxText('section_api')),
        CardGroup(children: [
          _config(Ionicons.link_outline, 'online_url', imageTranslateUrl.isEmpty ? onnxText('online_hint') : imageTranslateUrl,
              'imageTranslateUrl', imageTranslateUrl, group: 'mode_online'),
          _config(Ionicons.key_outline, 'online_key', _mask(imageTranslateKey), 'imageTranslateKey', imageTranslateKey,
              group: 'mode_online'),
          _config(Ionicons.cube_outline, 'online_model', imageTranslateApiModel, 'imageTranslateApiModel',
              imageTranslateApiModel, group: 'mode_online'),
          _config(Ionicons.key_outline, 'deepl_key', _mask(imageTranslateDeepLKey), 'imageTranslateDeepLKey',
              imageTranslateDeepLKey),
          _config(Ionicons.key_outline, 'google_key', _mask(imageTranslateGoogleKey), 'imageTranslateGoogleKey',
              imageTranslateGoogleKey),
        ]),
        SparkTranslateSettings(onChanged: _redraw),
        GroupLabel(onnxText('section_model')),
        CardGroup(children: [
          for (final model in translate) _model(model),
          for (final item in catalog)
            if (item.kind == 'nllb-translate') _catalog(item),
          _importRow('import_translate', 'import_translate_hint', translate: true),
        ]),
        GroupLabel(onnxText('section_parts')),
        CardGroup(children: [
          for (final model in state.models)
            if (onnxIsTranslatePart(model.kind)) _model(model),
          for (final item in catalog)
            if (onnxIsTranslatePart(item.kind)) _catalog(item),
        ]),
        GroupLabel('${onnxText('section_font')} · ${onnxText('font_hint')}'),
        CardGroup(children: [
          for (final model in state.models)
            if (model.kind == 'font') _model(model),
          for (final item in catalog)
            if (item.kind == 'font') _catalog(item),
        ]),
        GroupLabel(onnxText('section_settings')),
        CardGroup(children: [
          _setting(Ionicons.link_outline, 'prefix', onnxPrefixCaption(state.prefix), _editPrefix),
          _setting(
            Ionicons.language_outline,
            'source',
            translateSourceLabel(imageTranslateSource),
            () => _pickSetting(onnxText('source'), imageTranslateSource, [
              ('auto', onnxText('source_auto')),
              ('ja', onnxText('source_ja')),
              ('zh', onnxText('source_zh')),
              ('ko', onnxText('source_ko')),
              ('en', onnxText('source_en')),
            ], 'imageTranslateSource'),
          ),
          _setting(
            Ionicons.text_outline,
            'target',
            translateTargetLabel(imageTranslateTarget),
            () => _pickSetting(onnxText('target'), imageTranslateTarget, [
              ('zh-CN', onnxText('target_zh_cn')),
              ('zh-TW', onnxText('target_zh_tw')),
              ('ja', onnxText('target_ja')),
              ('ko', onnxText('target_ko')),
              ('en', onnxText('target_en')),
            ], 'imageTranslateTarget'),
          ),
          _setting(
            Ionicons.color_fill_outline,
            'erase',
            translateEraseLabel(imageTranslateErase),
            () => _pickColorSetting(
              'imageTranslateErase',
              onnxText('erase'),
              onnxText('erase_custom'),
              imageTranslateErase,
              [
                ('none', onnxText('erase_none')),
                ('white', onnxText('erase_white')),
                ('black', onnxText('erase_black')),
                ('whiteSoft', onnxText('erase_white_soft')),
                ('custom', onnxText('erase_custom')),
                ('lama', onnxText('erase_lama')),
              ],
              Colors.white,
            ),
          ),
          _setting(
            Ionicons.color_palette_outline,
            'font_color',
            translateColorLabel(imageTranslateColor),
            () => _pickColorSetting(
              'imageTranslateColor',
              onnxText('font_color'),
              onnxText('font_custom'),
              imageTranslateColor,
              [
                ('black', onnxText('font_black')),
                ('white', onnxText('font_white')),
                ('custom', onnxText('font_custom')),
              ],
              Colors.black,
            ),
          ),
        ]),
        GroupLabel(onnxText('settings_note_title')),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final note in const [
                'note_mark',
                'note_download',
                'note_mode',
                'note_erase',
                'note_device',
                'note_rename',
              ]) ...[
                Text(onnxText('${note}_title'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text)),
                const SizedBox(height: 4),
                Text(onnxText(note), style: TextStyle(fontSize: 12.5, height: 1.5, color: c.sub)),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _mask(String key) => key.isEmpty ? '' : '••••';

  Widget _option(String label, bool selected, VoidCallback onTap) => RowCard(
        icon: selected ? Ionicons.checkmark : Ionicons.ellipse_outline,
        color: selected ? context.c.blue : context.c.iconMute,
        label: label,
        chevron: false,
        onTap: onTap,
      );

  Widget _online(String mode, String title) =>
      _option(onnxText(title), imageTranslateMode == mode, () => _selectTranslate(mode, imageTranslateModel));

  /// 各接口的设置，不管选的是哪个都列出来。`group` 是接口名。
  Widget _config(IconData icon, String title, String sub, String key, String value, {String? group}) => RowCard(
        icon: icon,
        color: _green,
        label: group == null ? onnxText(title) : '${onnxText(group)} · ${onnxText(title)}',
        sub: sub,
        onTap: () => _editText(onnxText(title), key, value),
      );

  Widget _setting(IconData icon, String title, String sub, VoidCallback onTap) =>
      RowCard(icon: icon, color: _green, label: onnxText(title), sub: sub, onTap: onTap);

  Widget _importRow(String title, String hint, {required bool translate}) => RowCard(
        icon: Ionicons.folder_open_outline,
        color: _sky,
        label: onnxText(_importing ? 'importing' : title),
        sub: onnxText(hint),
        trailing: _importing
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : null,
        onTap: _importing ? null : () => _import(translate: translate),
      );

  /// 已安装的一项。只有图片加工在这里选用，翻译模型在「翻译接口」里选。
  Widget _model(OnnxModel model) {
    final c = context.c;
    final choice = model.isProcess;
    final selected = choice && model.id == onnxModelId;
    final testing = model.testing || model.waiting || _switching.contains(model.id);
    return RowCard(
      icon: selected
          ? Ionicons.checkmark
          : choice
              ? Ionicons.ellipse_outline
              : Ionicons.cube_outline,
      color: selected
          ? c.blue
          : choice
              ? c.iconMute
              : _purple,
      label: onnxSlowName(model.id, model.kind, model.name),
      sub: [
        [
          onnxKind(model.kind),
          if (model.isUpscale) '${model.native}×',
          onnxSize(model.size),
          if (model.license.isNotEmpty) onnxLicense(model.license),
        ].join(' · '),
        if (model.waiting && !model.testing) onnxText('device_waiting'),
        if (model.testing || _switching.contains(model.id)) onnxText('device_testing'),
      ].join('\n'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (testing)
            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else if (model.hasDevice)
            Pill(model.gpu ? 'GPU' : 'CPU', onTap: () => _chooseDevice(model)),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _more(model),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(Ionicons.ellipsis_horizontal, size: 20, color: c.iconMute),
            ),
          ),
        ],
      ),
      onTap: choice ? () => _select(model) : null,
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
            label: onnxSlowName(item.id, item.kind, item.name),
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
