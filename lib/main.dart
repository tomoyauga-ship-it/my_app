import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class DrinkRecord {
  final String type;
  final int amount;
  final double rating;
  final String date;
  final String store;
  final double percent; // ← 追加（アルコール度数）

  DrinkRecord({
    required this.type,
    required this.amount,
    required this.rating,
    required this.date,
    required this.store,
    required this.percent,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'amount': amount,
      'rating': rating,
      'date': date,
      'store': store,
      'percent': percent,
    };
  }

  factory DrinkRecord.fromJson(Map<String, dynamic> json) {
    return DrinkRecord(
      type: json['type'],
      amount: json['amount'],
      rating: (json['rating'] as num).toDouble(),
      date: json['date'],
      store: json['store'] ?? '',
      percent: (json['percent'] ?? 10).toDouble(), // ← 既存データは10%扱い
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drink Log',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const CalendarPage(),
    );
  }
}

class AddDrinkPage extends StatefulWidget {
  final DateTime date;

  const AddDrinkPage({super.key, required this.date});

  @override
  State<AddDrinkPage> createState() => _AddDrinkPageState();
}

class _AddDrinkPageState extends State<AddDrinkPage> {
  List<String> fixedTypes = ['ビール', '日本酒', 'ワイン', '焼酎', 'ウイスキー', 'カクテル'];
  List<String> types = [];
  Map<String, double> alcoholPercents = {}; // 種類ごとの度数

  String? selectedType;
  final TextEditingController amountController = TextEditingController();
  final TextEditingController storeController = TextEditingController();
  double rating = 3;

  List<String> storeHistory = []; // 店名履歴

  @override
  void initState() {
    super.initState();
    _loadTypes();
    _loadPercents();
    _loadStoreHistory();
  }

  Future<void> _loadTypes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('types');
    setState(() {
      types = saved ?? fixedTypes;
    });
  }

  Future<void> _loadPercents() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString("percents");
    if (jsonStr != null) {
      alcoholPercents = Map<String, double>.from(jsonDecode(jsonStr));
    } else {
      alcoholPercents = {
        'ビール': 5,
        '日本酒': 15,
        'ワイン': 12,
        '焼酎': 25,
        'ウイスキー': 40,
        'カクテル': 8,
      };
    }
    setState(() {});
  }

  Future<void> _savePercents() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("percents", jsonEncode(alcoholPercents));
  }

  Future<void> _loadStoreHistory() async {
    final prefs = await SharedPreferences.getInstance();
    storeHistory = prefs.getStringList("storeHistory") ?? [];
    setState(() {});
  }

  Future<void> _saveStoreHistory(String store) async {
    if (store.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (!storeHistory.contains(store)) {
      storeHistory.add(store);
      await prefs.setStringList("storeHistory", storeHistory);
    }
  }

  Future<void> _editPercentDialog() async {
    if (selectedType == null) return;

    final controller = TextEditingController(
      text: alcoholPercents[selectedType].toString(),
    );

    final result = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("${selectedType!} の度数を編集"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: "例：5（%）"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("キャンセル"),
            ),
            TextButton(
              onPressed: () {
                final value = double.tryParse(controller.text);
                if (value != null) {
                  Navigator.pop(context, value);
                } else {
                  Navigator.pop(context);
                }
              },
              child: const Text("保存"),
            ),
          ],
        );
      },
    );

    if (result != null) {
      alcoholPercents[selectedType!] = result;
      await _savePercents();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        "${widget.date.year}/${widget.date.month}/${widget.date.day}";

    return Scaffold(
      appBar: AppBar(title: Text("$dateLabel の記録を追加")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('お酒の種類'),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedType,
                    hint: const Text('選択してください'),
                    items: types.map((type) {
                      return DropdownMenuItem(value: type, child: Text(type));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedType = value;
                      });
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: _editPercentDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () async {
                    final controller = TextEditingController();
                    final result = await showDialog<String>(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          title: const Text('種類を追加'),
                          content: TextField(
                            controller: controller,
                            decoration: const InputDecoration(
                              hintText: '例：ハイボール',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('キャンセル'),
                            ),
                            TextButton(
                              onPressed: () {
                                if (controller.text.trim().isNotEmpty) {
                                  Navigator.pop(
                                    context,
                                    controller.text.trim(),
                                  );
                                } else {
                                  Navigator.pop(context);
                                }
                              },
                              child: const Text('追加'),
                            ),
                          ],
                        );
                      },
                    );

                    if (result != null && result.isNotEmpty) {
                      final prefs = await SharedPreferences.getInstance();
                      setState(() {
                        types.add(result);
                        alcoholPercents[result] = 10; // 初期値
                      });
                      await prefs.setStringList('types', types);
                      await _savePercents();
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text('量（ml）'),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: '例：350',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            const Text('店名（任意）'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: storeController,
                    decoration: const InputDecoration(
                      hintText: '例：鳥貴族、家飲み など',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  onSelected: (value) {
                    storeController.text = value;
                  },
                  itemBuilder: (context) {
                    return storeHistory
                        .map(
                          (store) =>
                              PopupMenuItem(value: store, child: Text(store)),
                        )
                        .toList();
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text('満足度'),
            Slider(
              value: rating,
              min: 1,
              max: 5,
              divisions: 4,
              label: rating.toString(),
              onChanged: (value) {
                setState(() {
                  rating = value;
                });
              },
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.save),
                onPressed: () async {
                  if (selectedType == null || amountController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('種類と量を入力してください')),
                    );
                    return;
                  }

                  final prefs = await SharedPreferences.getInstance();
                  List<String> records = prefs.getStringList('records') ?? [];

                  final record = DrinkRecord(
                    type: selectedType!,
                    amount: int.parse(amountController.text),
                    rating: rating,
                    date: widget.date.toIso8601String(),
                    store: storeController.text,
                    percent: alcoholPercents[selectedType!] ?? 10,
                  );

                  records.add(jsonEncode(record.toJson()));
                  await prefs.setStringList('records', records);

                  await _saveStoreHistory(storeController.text);

                  Navigator.pop(context);
                },
                label: const Text('保存'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;

  List<DrinkRecord> allRecords = [];

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  void _loadRecords() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> raw = prefs.getStringList('records') ?? [];

    allRecords = raw.map((e) => DrinkRecord.fromJson(jsonDecode(e))).toList();

    setState(() {});

    _checkWarning(); // ← 3日連続飲酒チェック
  }

  void _checkWarning() {
    final dates =
        allRecords
            .map((r) => DateTime.parse(r.date))
            .map((d) => DateTime(d.year, d.month, d.day))
            .toSet()
            .toList()
          ..sort();

    int streak = 1;

    for (int i = 1; i < dates.length; i++) {
      final prev = dates[i - 1];
      final curr = dates[i];

      if (curr.difference(prev).inDays == 1) {
        streak++;
        if (streak >= 3) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("3日連続で飲んでいます。少し休みましょう")));
          return;
        }
      } else {
        streak = 1;
      }
    }
  }

  int _totalForDay(DateTime day) {
    return allRecords
        .where((r) {
          final d = DateTime.parse(r.date);
          return d.year == day.year && d.month == day.month && d.day == day.day;
        })
        .fold(0, (sum, r) => sum + r.amount);
  }

  @override
  Widget build(BuildContext context) {
    final selectedRecords = selectedDay == null
        ? []
        : allRecords.where((r) {
            final d = DateTime.parse(r.date);
            return d.year == selectedDay!.year &&
                d.month == selectedDay!.month &&
                d.day == selectedDay!.day;
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('カレンダー'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      StatsMenuPage(allRecords: allRecords, month: focusedDay),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(8),
            child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: focusedDay,
              selectedDayPredicate: (day) => isSameDay(selectedDay, day),
              onDaySelected: (selected, focused) {
                setState(() {
                  selectedDay = selected;
                  focusedDay = focused;
                });

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddDrinkPage(date: selected),
                  ),
                ).then((_) => _loadRecords());
              },
              calendarFormat: CalendarFormat.month,
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, focused) {
                  final total = _totalForDay(day);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${day.day}'),
                      if (total > 0)
                        Text(
                          '${total}ml',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.teal,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),

          Expanded(
            child: selectedRecords.isEmpty
                ? const Center(child: Text("この日の記録はありません"))
                : ListView.builder(
                    itemCount: selectedRecords.length,
                    itemBuilder: (context, index) {
                      final r = selectedRecords[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text("${r.type}（${r.amount}ml）"),
                          subtitle: Text(
                            "満足度：${r.rating}\n店名：${r.store.isEmpty ? '（未入力）' : r.store}",
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    RecordDetailPage(record: r),
                              ),
                            ).then((_) => _loadRecords());
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class RecordDetailPage extends StatelessWidget {
  final DrinkRecord record;

  const RecordDetailPage({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final d = DateTime.parse(record.date);
    final dateLabel = "${d.year}/${d.month}/${d.day}";
    return Scaffold(
      appBar: AppBar(title: const Text("記録の詳細")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("日付：$dateLabel", style: const TextStyle(fontSize: 18)),
            Text("種類：${record.type}", style: const TextStyle(fontSize: 18)),
            Text("量：${record.amount} ml", style: const TextStyle(fontSize: 18)),
            Text("満足度：${record.rating}", style: const TextStyle(fontSize: 18)),
            Text(
              "店名：${record.store.isEmpty ? '（未入力）' : record.store}",
              style: const TextStyle(fontSize: 18),
            ),
            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditDrinkPage(record: record),
                    ),
                  ).then((_) => Navigator.pop(context));
                },
                child: const Text("編集する"),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.withOpacity(0.1),
                  foregroundColor: Colors.red,
                ),
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  List<String> raw = prefs.getStringList('records') ?? [];

                  raw.removeWhere((e) {
                    final r = DrinkRecord.fromJson(jsonDecode(e));
                    return r.date == record.date &&
                        r.type == record.type &&
                        r.amount == record.amount &&
                        r.rating == record.rating &&
                        r.store == record.store;
                  });

                  await prefs.setStringList('records', raw);

                  Navigator.pop(context);
                },
                child: const Text("削除する"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditDrinkPage extends StatefulWidget {
  final DrinkRecord record;

  const EditDrinkPage({super.key, required this.record});

  @override
  State<EditDrinkPage> createState() => _EditDrinkPageState();
}

class _EditDrinkPageState extends State<EditDrinkPage> {
  List<String> fixedTypes = ['ビール', '日本酒', 'ワイン', '焼酎', 'ウイスキー', 'カクテル'];
  List<String> types = [];
  Map<String, double> alcoholPercents = {}; // 度数

  late String selectedType;
  late TextEditingController amountController;
  late TextEditingController storeController;
  late double rating;

  List<String> storeHistory = []; // 店名履歴

  @override
  void initState() {
    super.initState();
    selectedType = widget.record.type;
    amountController = TextEditingController(
      text: widget.record.amount.toString(),
    );
    storeController = TextEditingController(text: widget.record.store);
    rating = widget.record.rating;

    _loadTypes();
    _loadPercents();
    _loadStoreHistory();
  }

  Future<void> _loadTypes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('types');
    setState(() {
      types = saved ?? fixedTypes;
      if (!types.contains(selectedType)) {
        types.add(selectedType);
      }
    });
  }

  Future<void> _loadPercents() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString("percents");
    if (jsonStr != null) {
      alcoholPercents = Map<String, double>.from(jsonDecode(jsonStr));
    } else {
      alcoholPercents = {
        'ビール': 5,
        '日本酒': 15,
        'ワイン': 12,
        '焼酎': 25,
        'ウイスキー': 40,
        'カクテル': 8,
      };
    }

    // 古いデータに percent が無い場合の補完
    alcoholPercents.putIfAbsent(selectedType, () => widget.record.percent);

    setState(() {});
  }

  Future<void> _savePercents() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("percents", jsonEncode(alcoholPercents));
  }

  Future<void> _loadStoreHistory() async {
    final prefs = await SharedPreferences.getInstance();
    storeHistory = prefs.getStringList("storeHistory") ?? [];
    setState(() {});
  }

  Future<void> _saveStoreHistory(String store) async {
    if (store.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (!storeHistory.contains(store)) {
      storeHistory.add(store);
      await prefs.setStringList("storeHistory", storeHistory);
    }
  }

  Future<void> _editPercentDialog() async {
    final controller = TextEditingController(
      text: alcoholPercents[selectedType].toString(),
    );

    final result = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("${selectedType} の度数を編集"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: "例：5（%）"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("キャンセル"),
            ),
            TextButton(
              onPressed: () {
                final value = double.tryParse(controller.text);
                if (value != null) {
                  Navigator.pop(context, value);
                } else {
                  Navigator.pop(context);
                }
              },
              child: const Text("保存"),
            ),
          ],
        );
      },
    );

    if (result != null) {
      alcoholPercents[selectedType] = result;
      await _savePercents();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.parse(widget.record.date);
    final dateLabel = "${d.year}/${d.month}/${d.day}";

    return Scaffold(
      appBar: AppBar(title: Text("$dateLabel の記録を編集")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('お酒の種類'),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedType,
                    items: types.map((type) {
                      return DropdownMenuItem(value: type, child: Text(type));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedType = value!;
                      });
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: _editPercentDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () async {
                    final controller = TextEditingController();
                    final result = await showDialog<String>(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          title: const Text('種類を追加'),
                          content: TextField(
                            controller: controller,
                            decoration: const InputDecoration(
                              hintText: '例：ハイボール',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('キャンセル'),
                            ),
                            TextButton(
                              onPressed: () {
                                if (controller.text.trim().isNotEmpty) {
                                  Navigator.pop(
                                    context,
                                    controller.text.trim(),
                                  );
                                } else {
                                  Navigator.pop(context);
                                }
                              },
                              child: const Text('追加'),
                            ),
                          ],
                        );
                      },
                    );

                    if (result != null && result.isNotEmpty) {
                      final prefs = await SharedPreferences.getInstance();
                      setState(() {
                        types.add(result);
                        alcoholPercents[result] = 10; // 初期値
                      });
                      await prefs.setStringList('types', types);
                      await _savePercents();
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text('量（ml）'),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),

            const SizedBox(height: 20),

            const Text('店名（任意）'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: storeController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  onSelected: (value) {
                    storeController.text = value;
                  },
                  itemBuilder: (context) {
                    return storeHistory
                        .map(
                          (store) =>
                              PopupMenuItem(value: store, child: Text(store)),
                        )
                        .toList();
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text('満足度'),
            Slider(
              value: rating,
              min: 1,
              max: 5,
              divisions: 4,
              label: rating.toString(),
              onChanged: (value) {
                setState(() {
                  rating = value;
                });
              },
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.save),
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  List<String> raw = prefs.getStringList('records') ?? [];

                  raw.removeWhere((e) {
                    final r = DrinkRecord.fromJson(jsonDecode(e));
                    return r.date == widget.record.date &&
                        r.type == widget.record.type &&
                        r.amount == widget.record.amount &&
                        r.rating == widget.record.rating &&
                        r.store == widget.record.store;
                  });

                  final updated = DrinkRecord(
                    type: selectedType,
                    amount: int.parse(amountController.text),
                    rating: rating,
                    date: widget.record.date,
                    store: storeController.text,
                    percent: alcoholPercents[selectedType] ?? 10,
                  );

                  raw.add(jsonEncode(updated.toJson()));
                  await prefs.setStringList('records', raw);

                  await _saveStoreHistory(storeController.text);

                  Navigator.pop(context);
                },
                label: const Text("保存"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatsMenuPage extends StatefulWidget {
  final List<DrinkRecord> allRecords;
  final DateTime month;

  const StatsMenuPage({
    super.key,
    required this.allRecords,
    required this.month,
  });

  @override
  State<StatsMenuPage> createState() => _StatsMenuPageState();
}

class _StatsMenuPageState extends State<StatsMenuPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("飲酒データ")),
      body: ListView(
        children: [
          ListTile(
            title: const Text("飲酒量（ml）を見る"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DrinkAmountPage(
                    allRecords: widget.allRecords,
                    month: widget.month,
                  ),
                ),
              );
            },
          ),

          ListTile(
            title: const Text("アルコール量（g）を見る"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AlcoholAmountPage(
                    allRecords: widget.allRecords,
                    month: widget.month,
                  ),
                ),
              );
            },
          ),
        ], // ← ★ これが抜けていた！
      ),
    );
  }
}

class DrinkAmountPage extends StatelessWidget {
  final List<DrinkRecord> allRecords;
  final DateTime month;

  const DrinkAmountPage({
    super.key,
    required this.allRecords,
    required this.month,
  });

  Map<int, int> _monthlyTotals() {
    final map = <int, int>{};
    for (final r in allRecords) {
      final d = DateTime.parse(r.date);
      if (d.year == month.year && d.month == month.month) {
        map[d.day] = (map[d.day] ?? 0) + r.amount;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final totals = _monthlyTotals();
    final days = totals.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text("飲酒量（ml）")),
      body: totals.isEmpty
          ? const Center(child: Text("この月の記録はありません"))
          : ListView.builder(
              itemCount: days.length,
              itemBuilder: (context, index) {
                final day = days[index];
                final total = totals[day]!;
                return ListTile(
                  title: Text("$day 日"),
                  subtitle: Text("$total ml"),
                );
              },
            ),
    );
  }
}

class AlcoholAmountPage extends StatelessWidget {
  final List<DrinkRecord> allRecords;
  final DateTime month;

  const AlcoholAmountPage({
    super.key,
    required this.allRecords,
    required this.month,
  });

  double _percent(String type) {
    switch (type) {
      case 'ビール':
        return 5;
      case '日本酒':
        return 15;
      case 'ワイン':
        return 12;
      case '焼酎':
        return 25;
      case 'ウイスキー':
        return 40;
      case 'カクテル':
        return 8;
      default:
        return 10;
    }
  }

  double _alcoholGram(DrinkRecord r) {
    return r.amount * _percent(r.type) * 0.8 / 100;
  }

  Map<int, double> _monthlyAlcoholTotals() {
    final map = <int, double>{};
    for (final r in allRecords) {
      final d = DateTime.parse(r.date);
      if (d.year == month.year && d.month == month.month) {
        map[d.day] = (map[d.day] ?? 0) + _alcoholGram(r);
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final totals = _monthlyAlcoholTotals();
    final days = totals.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text("アルコール量（g）")),
      body: totals.isEmpty
          ? const Center(child: Text("この月の記録はありません"))
          : ListView.builder(
              itemCount: days.length,
              itemBuilder: (context, index) {
                final day = days[index];
                final total = totals[day]!;
                return ListTile(
                  title: Text("$day 日"),
                  subtitle: Text("${total.toStringAsFixed(1)} g"),
                );
              },
            ),
    );
  }
}
