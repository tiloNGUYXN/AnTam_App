import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBService {
  static Database? _db;

  // Khởi tạo Database
  static Future<Database> getDB() async {
    if (_db != null) return _db!;

    _db = await openDatabase(
      join(await getDatabasesPath(), 'antam_database.db'),
      version: 2, // Đã tăng version lên 2 để cập nhật cấu trúc bảng
      onCreate: (db, version) async {
        // Tạo bảng lần đầu (Kèm luôn cột note)
        await db.execute('''
          CREATE TABLE medicines(
            id INTEGER PRIMARY KEY,
            name TEXT,
            dose TEXT,
            time TEXT,
            isDaily INTEGER,
            loudAlarm INTEGER,
            notifyChild INTEGER,
            note TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Nếu máy đã lỡ tạo version 1 cũ, tự động thêm cột 'note' vào để không bị lỗi
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE medicines ADD COLUMN note TEXT;");
        }
      },
    );
    return _db!;
  }

  // Thêm thuốc mới
  static Future<int> insertMedicine(Map<String, dynamic> data) async {
    final db = await getDB();
    // ConflictAlgorithm.replace giúp ghi đè nếu trùng ID
    return await db.insert(
      "medicines",
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Lấy danh sách toàn bộ thuốc (ĐÃ SỬA: Sắp xếp theo thứ tự Giờ uống tăng dần)
  static Future<List<Map<String, dynamic>>> getMedicines() async {
    final db = await getDB();
    return await db.query("medicines", orderBy: "time ASC");
  }

  // Xóa thuốc
  static Future<void> deleteMedicine(int id) async {
    final db = await getDB();
    await db.delete("medicines", where: "id = ?", whereArgs: [id]);
  }
}
