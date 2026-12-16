import 'dart:convert';

import 'package:event/event.dart';
import 'package:flutter/material.dart';
import 'package:marie/basic/commons.dart';
import 'package:marie/basic/methods.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

const _defaultHost = "https://edge2.crestmetric.com";
const _hostMap = {
  "https://www.cloudwn.shop": "CLOUDSHOP",
  "https://www.wnmanga.shop": "MANGASHOP",
  "https://www.wnacg.buzz": "ACGBUZZ",
  "https://www.wnacg.site": "ACGSITE",
  "https://www.wnacg05.cc": "05CC",
  "https://www.wn01.cfd": "01CFD",
  "https://www.wn01.shop": "01SHOP",
  "https://www.wn07.ru": "07RU",
};

late String host;
final hostEvent = Event();

Future initHost() async {
  if (await methods.loadProperty(k: "fc_host") == "") {
    await methods.saveProperty(k: "fc_host", v: "true");
    await methods.saveProperty(k: "host", v: _defaultHost);
  }
  host = await methods.loadProperty(k: "host");
  if (host == "") {
    host = _defaultHost;
  }
}

Future _updateHost(String choose) async {
  await methods.saveProperty(k: "host", v: choose);
  host = choose;
  hostEvent.broadcast();
}

currentHost() {
  return _hostMap[host] ?? "自定义";
}

Future chooseHost(BuildContext context) async {
  var choose =
      await chooseListDialog(context, values: ["选择预设", "手动输入"], title: '分流');
  if ("选择预设" == choose) {
    choose = await chooseMapDialog(context,
        title: "分流",
        values: _hostMap.map((key, value) => MapEntry(value, key)));
    if (choose != null) {
      await _updateHost(choose);
    }
  } else if ("手动输入" == choose) {
    choose = await displayTextInputDialog(context, src: host);
    if (choose != null) {
      await _updateHost(choose);
    }
  }
}

Widget hostSetting() {
  return Builder(builder: (context) {
    return ListTile(
      title: const Text("线路切换"),
      subtitle: const Text("接口线路与图片线路"),
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LineScreen()));
      },
    );
  });
}

class LineScreen extends StatefulWidget {
  const LineScreen({super.key});

  @override
  State<LineScreen> createState() => _LineScreenState();
}

class _LineScreenState extends State<LineScreen> {
  Map<String, dynamic> _lines = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rust.linesJson();
      setState(() {
        _lines = jsonDecode(raw) as Map<String, dynamic>;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = "$e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final apis = (_lines["apis"] as List?)?.map((e) => "$e").toList() ?? [];
    final imgs = (_lines["imgs"] as List?)?.map((e) => "$e").toList() ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text("线路切换")),
      body: ListView(
        children: [
          if (_error != null) ListTile(title: Text(_error!)),
          const ListTile(title: Text("接口线路")),
          for (final line in apis)
            ListTile(
              title: Text(line),
              trailing: line == _lines["api"] ? const Icon(Icons.check) : null,
              onTap: () async {
                await rust.setApiLine(line: line);
                await _load();
              },
            ),
          const ListTile(title: Text("图片线路")),
          for (final line in imgs)
            ListTile(
              title: Text(line),
              trailing: line == _lines["img"] ? const Icon(Icons.check) : null,
              onTap: () async {
                await rust.setImgLine(line: line);
                await _load();
              },
            ),
        ],
      ),
    );
  }
}
