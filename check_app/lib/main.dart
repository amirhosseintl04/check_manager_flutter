import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_localizations/flutter_localizations.dart';

// 🔴🔴🔴 توجه: این آدرس را با IP لپتاپ خود جایگزین کنید 🔴🔴🔴
const String BASE_URL = "http://192.168.1.8:8000";

// 🔴🔴🔴 برای مثال: "http://192.168.1.10:8000" 🔴🔴🔴

void main() {
  runApp(const CheckApp());
}

// --- مدل داده در فلاتر ---
class Check {
  final int? id;
  final String payee;
  final double amount;
  final String dueDate;
  final String? description;

  Check({
    this.id,
    required this.payee,
    required this.amount,
    required this.dueDate,
    this.description,
  });

  // از JSON به آبجکت Check
  factory Check.fromJson(Map<String, dynamic> json) {
    return Check(
      id: json['id'],
      payee: json['payee'],
      amount: (json['amount'] as num).toDouble(),
      dueDate: json['due_date'],
      description: json['description'],
    );
  }

  // از آبجکت Check به JSON (برای ارسال به سرور)
  Map<String, dynamic> toJson() {
    return {
      'payee': payee,
      'amount': amount,
      'due_date': dueDate,
      'description': description,
    };
  }
}

// --- سرویس ارتباط با API ---
class ApiService {
  final client = http.Client();

  // ۱. خواندن همه‌ی چک‌ها
  Future<List<Check>> getChecks() async {
    final response = await client.get(Uri.parse('$BASE_URL/checks/'));
    if (response.statusCode == 200) {
      List<dynamic> jsonList = json.decode(utf8.decode(response.bodyBytes));
      return jsonList.map((json) => Check.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load checks');
    }
  }

  // ۲. ثبت چک جدید
  Future<Check> createCheck(Check check) async {
    final response = await client.post(
      Uri.parse('$BASE_URL/checks/'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(check.toJson()),
    );
    if (response.statusCode == 200) {
      return Check.fromJson(json.decode(utf8.decode(response.bodyBytes)));
    } else {
      throw Exception('Failed to create check');
    }
  }

  // ۳. ویرایش چک
  Future<Check> updateCheck(int id, Check check) async {
    final response = await client.put(
      Uri.parse('$BASE_URL/checks/$id'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(check.toJson()),
    );
    if (response.statusCode == 200) {
      return Check.fromJson(json.decode(utf8.decode(response.bodyBytes)));
    } else {
      throw Exception('Failed to update check');
    }
  }

  // ۴. حذف چک
  Future<void> deleteCheck(int id) async {
    final response = await client.delete(Uri.parse('$BASE_URL/checks/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete check');
    }
  }
}

// --- رابط کاربری ---
class CheckApp extends StatelessWidget {
  const CheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مدیریت چک',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Tahoma', // برای خوانایی بهتر (اختیاری)
      ),
      home: const CheckListPage(),
      debugShowCheckedModeBanner: false,
      // پشتیبانی از راست‌چین
      // Use the predefined delegates list which includes Cupertino localizations
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('fa', ''), // فارسی
      ],
      locale: const Locale('fa', ''),
    );
  }
}

class CheckListPage extends StatefulWidget {
  const CheckListPage({super.key});

  @override
  _CheckListPageState createState() => _CheckListPageState();
}

class _CheckListPageState extends State<CheckListPage> {
  final ApiService apiService = ApiService();
  late Future<List<Check>> _checksFuture;

  @override
  void initState() {
    super.initState();
    _loadChecks();
  }

  // تابع برای بارگذاری مجدد لیست از سرور
  void _loadChecks() {
    setState(() {
      _checksFuture = apiService.getChecks();
    });
  }

  // نمایش فرم ثبت / ویرایش
  void _showCheckForm({Check? check}) {
    final formKey = GlobalKey<FormState>();
    final payeeController = TextEditingController(text: check?.payee);
    final amountController = TextEditingController(
      text: check?.amount.toString(),
    );
    final dateController = TextEditingController(text: check?.dueDate);
    final descController = TextEditingController(text: check?.description);

    final isEditing = check != null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'ویرایش چک' : 'ثبت چک جدید'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: payeeController,
                    decoration: const InputDecoration(labelText: 'در وجه'),
                    validator: (value) =>
                        value!.isEmpty ? 'نام دریافت کننده الزامی است' : null,
                  ),
                  TextFormField(
                    controller: amountController,
                    decoration: const InputDecoration(labelText: 'مبلغ (ریال)'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value!.isEmpty ? 'مبلغ الزامی است' : null,
                  ),
                  TextFormField(
                    controller: dateController,
                    decoration: const InputDecoration(
                      labelText: 'تاریخ سررسید (مثال: 1403/09/01)',
                    ),
                    validator: (value) =>
                        value!.isEmpty ? 'تاریخ الزامی است' : null,
                  ),
                  TextFormField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'توضیحات (اختیاری)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final newCheck = Check(
                    id: check
                        ?.id, // null در حالت ساخت، مقدار دار در حالت ویرایش
                    payee: payeeController.text,
                    amount: double.parse(amountController.text),
                    dueDate: dateController.text,
                    description: descController.text,
                  );

                  try {
                    if (isEditing) {
                      await apiService.updateCheck(newCheck.id!, newCheck);
                    } else {
                      await apiService.createCheck(newCheck);
                    }
                    Navigator.of(context).pop();
                    _loadChecks(); // بارگذاری مجدد لیست پس از عملیات موفق
                  } catch (e) {
                    // نمایش خطا
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('خطا در عملیات: ${e.toString()}')),
                    );
                  }
                }
              },
              child: const Text('ذخیره'),
            ),
          ],
        );
      },
    );
  }

  // حذف چک
  void _deleteCheck(int id) async {
    try {
      await apiService.deleteCheck(id);
      _loadChecks(); // بارگذاری مجدد
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('چک با موفقیت حذف شد')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('خطا در حذف: ${e.toString()}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت چک‌های من'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadChecks, // دکمه رفرش
          ),
        ],
      ),
      body: FutureBuilder<List<Check>>(
        future: _checksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Text(
                'خطا در بارگذاری اطلاعات.\nآیا سرور روشن است؟\nآیا IP را درست وارد کردید؟\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('هیچ چکی ثبت نشده است.'));
          }

          final checks = snapshot.data!;

          // این همون "جدول نمایش" شماست
          return ListView.builder(
            itemCount: checks.length,
            itemBuilder: (context, index) {
              final check = checks[index];
              return Card(
                margin: const EdgeInsets.all(8.0),
                child: ListTile(
                  title: Text(
                    check.payee,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'مبلغ: ${check.amount} ریال\nسررسید: ${check.dueDate}',
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // دکمه ویرایش
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showCheckForm(check: check),
                      ),
                      // دکمه حذف
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteCheck(check.id!),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      // دکمه شناور برای ثبت چک جدید
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCheckForm(),
        tooltip:
            'ثبت چک جدید', // فرم را بدون چک اولیه باز می‌کند (یعنی حالت "ثبت")
        child: const Icon(Icons.add),
      ),
    );
  }
}
