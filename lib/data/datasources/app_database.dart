import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/security/pci_dss_helper.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._init();
  static Database? _database;

  AppDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(AppConstants.dbName);
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    final db = await openDatabase(
      path,
      version: 6,
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onOpen: (db) async {
        await _createTables(db);
        await _migrateSchema(db);
        await _ensureDataSeeded(db);
      },
    );

    return db;
  }

  static Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        pin_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        barcode TEXT,
        category TEXT NOT NULL,
        price REAL NOT NULL,
        cost REAL NOT NULL DEFAULT 0.0,
        stock_quantity REAL NOT NULL DEFAULT 0.0,
        unit TEXT NOT NULL DEFAULT 'pcs',
        image_url TEXT,
        is_taxable INTEGER NOT NULL DEFAULT 1,
        color_hex TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales (
        id TEXT PRIMARY KEY,
        receipt_number TEXT NOT NULL UNIQUE,
        cashier_id TEXT NOT NULL,
        cashier_name TEXT NOT NULL,
        customer_id TEXT,
        customer_name TEXT,
        subtotal REAL NOT NULL,
        discount_amount REAL NOT NULL DEFAULT 0.0,
        tax_amount REAL NOT NULL,
        total_amount REAL NOT NULL,
        payment_method TEXT NOT NULL,
        tendered_amount REAL NOT NULL,
        change_amount REAL NOT NULL DEFAULT 0.0,
        card_last4 TEXT,
        status TEXT NOT NULL DEFAULT 'completed',
        original_receipt_number TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_price REAL NOT NULL,
        discount_percent REAL NOT NULL DEFAULT 0.0,
        total_price REAL NOT NULL,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        id INTEGER PRIMARY KEY DEFAULT 1,
        storeName TEXT,
        storeAddress TEXT,
        taxId TEXT,
        currencySymbol TEXT,
        currencyCode TEXT,
        taxRate REAL,
        locale TEXT,
        receiptFooter TEXT,
        printerAddress TEXT,
        isDarkTheme INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL UNIQUE,
        card_or_qr_code TEXT NOT NULL UNIQUE,
        bonus_balance REAL NOT NULL DEFAULT 0.0,
        personal_discount_percent REAL NOT NULL DEFAULT 0.0,
        tier TEXT NOT NULL DEFAULT 'bronze',
        total_spent REAL NOT NULL DEFAULT 0.0,
        registered_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_operations (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        comment TEXT,
        performed_by_user_id TEXT NOT NULL,
        performed_by_user_name TEXT NOT NULL,
        approved_by_user_id TEXT,
        approved_by_user_name TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shifts (
        id TEXT PRIMARY KEY,
        shift_number INTEGER NOT NULL,
        cashier_id TEXT NOT NULL,
        cashier_name TEXT NOT NULL,
        opened_at TEXT NOT NULL,
        closed_at TEXT,
        opening_cash REAL NOT NULL,
        closing_cash REAL,
        expected_cash REAL,
        cash_difference REAL,
        total_revenue REAL NOT NULL DEFAULT 0.0,
        sales_count INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'open'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        level TEXT NOT NULL,
        tag TEXT NOT NULL,
        message TEXT NOT NULL,
        stack_trace TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _migrateSchema(Database db) async {
    try {
      await db.execute('ALTER TABLE sales ADD COLUMN customer_id TEXT');
    } catch (_) {}

    try {
      await db.execute('ALTER TABLE sales ADD COLUMN customer_name TEXT');
    } catch (_) {}

    try {
      await db.execute("ALTER TABLE sales ADD COLUMN status TEXT DEFAULT 'completed'");
    } catch (_) {}

    try {
      await db.execute('ALTER TABLE sales ADD COLUMN original_receipt_number TEXT');
    } catch (_) {}

    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS shifts (
          id TEXT PRIMARY KEY,
          shift_number INTEGER NOT NULL,
          cashier_id TEXT NOT NULL,
          cashier_name TEXT NOT NULL,
          opened_at TEXT NOT NULL,
          closed_at TEXT,
          opening_cash REAL NOT NULL,
          closing_cash REAL,
          expected_cash REAL,
          cash_difference REAL,
          total_revenue REAL NOT NULL DEFAULT 0.0,
          sales_count INTEGER NOT NULL DEFAULT 0,
          status TEXT NOT NULL DEFAULT 'open'
        )
      ''');
    } catch (_) {}
  }

  static Future<void> _ensureDataSeeded(Database db) async {
    // Users
    await db.insert('users', {
      'id': 'usr_cashier_1',
      'name': 'Олена (Касир)',
      'pin_hash': PciDssHelper.hashPin('0000'),
      'role': 'cashier',
      'is_active': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await db.insert('users', {
      'id': 'usr_manager_1',
      'name': 'Максим (Старший касир)',
      'pin_hash': PciDssHelper.hashPin('2222'),
      'role': 'manager',
      'is_active': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await db.insert('users', {
      'id': 'usr_admin_1',
      'name': 'Олексій (Адміністратор)',
      'pin_hash': PciDssHelper.hashPin('1111'),
      'role': 'admin',
      'is_active': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Settings
    final settingsCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM settings')) ?? 0;
    if (settingsCount == 0) {
      await db.insert('settings', {
        'id': 1,
        'storeName': 'OpenPOS Coffee & Food',
        'storeAddress': 'вул. Хрещатик, 1, Київ',
        'taxId': 'UA-84920412',
        'currencySymbol': '₴',
        'currencyCode': 'UAH',
        'taxRate': 20.0,
        'locale': 'uk',
        'receiptFooter': 'Дякуємо за візит! Смачного дня!',
        'printerAddress': '192.168.1.100',
        'isDarkTheme': 0,
      });
    }

    // Customers
    await db.insert('customers', {
      'id': 'cust_1',
      'name': 'Олександр Коваленко',
      'phone': '0971234567',
      'card_or_qr_code': 'QR-98421',
      'bonus_balance': 75.0,
      'personal_discount_percent': 5.0,
      'tier': 'silver',
      'total_spent': 1500.0,
      'registered_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await db.insert('customers', {
      'id': 'cust_2',
      'name': 'Ірина Мельник (VIP)',
      'phone': '0509876543',
      'card_or_qr_code': 'QR-11223',
      'bonus_balance': 250.0,
      'personal_discount_percent': 10.0,
      'tier': 'vip',
      'total_spent': 4800.0,
      'registered_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // 24 Products
    final richDemoProducts = [
      {'id': 'prod_01', 'name': 'Капучино 250мл', 'barcode': '482000001001', 'category': 'Кава та Напої', 'price': 55.0, 'cost': 18.0, 'stock_quantity': 150.0, 'unit': 'pcs', 'color_hex': 'FF8D6E63'},
      {'id': 'prod_02', 'name': 'Латте 350мл', 'barcode': '482000001002', 'category': 'Кава та Напої', 'price': 65.0, 'cost': 22.0, 'stock_quantity': 120.0, 'unit': 'pcs', 'color_hex': 'FFA1887F'},
      {'id': 'prod_03', 'name': 'Еспресо', 'barcode': '482000001003', 'category': 'Кава та Напої', 'price': 40.0, 'cost': 12.0, 'stock_quantity': 200.0, 'unit': 'pcs', 'color_hex': 'FF6D4C41'},
      {'id': 'prod_04', 'name': 'Флет Вайт 200мл', 'barcode': '482000001004', 'category': 'Кава та Напої', 'price': 70.0, 'cost': 24.0, 'stock_quantity': 80.0, 'unit': 'pcs', 'color_hex': 'FF5D4037'},
      {'id': 'prod_05', 'name': 'Американо з молоком', 'barcode': '482000001005', 'category': 'Кава та Напої', 'price': 48.0, 'cost': 14.0, 'stock_quantity': 110.0, 'unit': 'pcs', 'color_hex': 'FF795548'},
      {'id': 'prod_06', 'name': 'Чай зелений з жасмином', 'barcode': '482000001006', 'category': 'Кава та Напої', 'price': 45.0, 'cost': 10.0, 'stock_quantity': 90.0, 'unit': 'pcs', 'color_hex': 'FFAED581'},
      {'id': 'prod_07', 'name': 'Чай матча латте', 'barcode': '482000001007', 'category': 'Кава та Напої', 'price': 80.0, 'cost': 30.0, 'stock_quantity': 40.0, 'unit': 'pcs', 'color_hex': 'FF81C784'},
      {'id': 'prod_08', 'name': 'Лимонад цитрусовий 0.4л', 'barcode': '482000001008', 'category': 'Кава та Напої', 'price': 60.0, 'cost': 18.0, 'stock_quantity': 65.0, 'unit': 'pcs', 'color_hex': 'FFFFD54F'},
      {'id': 'prod_09', 'name': 'Вода Моршинська 0.5л', 'barcode': '482000001009', 'category': 'Кава та Напої', 'price': 28.0, 'cost': 12.0, 'stock_quantity': 180.0, 'unit': 'pcs', 'color_hex': 'FF64B5F6'},
      {'id': 'prod_10', 'name': 'Coca-Cola 0.33л ж/б', 'barcode': '482000001010', 'category': 'Кава та Напої', 'price': 35.0, 'cost': 16.0, 'stock_quantity': 95.0, 'unit': 'pcs', 'color_hex': 'FFE57373'},
      {'id': 'prod_11', 'name': 'Круасан класичний вершковий', 'barcode': '482000002001', 'category': 'Випічка та Десерти', 'price': 50.0, 'cost': 20.0, 'stock_quantity': 40.0, 'unit': 'pcs', 'color_hex': 'FFFFB74D'},
      {'id': 'prod_12', 'name': 'Круасан з шоколадом Nutella', 'barcode': '482000002002', 'category': 'Випічка та Десерти', 'price': 65.0, 'cost': 28.0, 'stock_quantity': 35.0, 'unit': 'pcs', 'color_hex': 'FFFFA726'},
      {'id': 'prod_13', 'name': 'Мафін чорничний', 'barcode': '482000002003', 'category': 'Випічка та Десерти', 'price': 52.0, 'cost': 22.0, 'stock_quantity': 30.0, 'unit': 'pcs', 'color_hex': 'FFBA68C8'},
      {'id': 'prod_14', 'name': 'Чізкейк Нью-Йорк', 'barcode': '482000002004', 'category': 'Випічка та Десерти', 'price': 95.0, 'cost': 45.0, 'stock_quantity': 20.0, 'unit': 'pcs', 'color_hex': 'FFFFE082'},
      {'id': 'prod_15', 'name': 'Еклер з солоною карамеллю', 'barcode': '482000002005', 'category': 'Випічка та Десерти', 'price': 60.0, 'cost': 26.0, 'stock_quantity': 25.0, 'unit': 'pcs', 'color_hex': 'FFFFCC80'},
      {'id': 'prod_16', 'name': 'Сирники домашні з джемом', 'barcode': '482000002006', 'category': 'Випічка та Десерти', 'price': 85.0, 'cost': 35.0, 'stock_quantity': 18.0, 'unit': 'pcs', 'color_hex': 'FFFFD54F'},
      {'id': 'prod_17', 'name': 'Сендвіч з шинкою та Чеддером', 'barcode': '482000003001', 'category': 'Снеки та Їжа', 'price': 95.0, 'cost': 45.0, 'stock_quantity': 25.0, 'unit': 'pcs', 'color_hex': 'FF81C784'},
      {'id': 'prod_18', 'name': 'Паніні з куркою гриль', 'barcode': '482000003002', 'category': 'Снеки та Їжа', 'price': 110.0, 'cost': 55.0, 'stock_quantity': 20.0, 'unit': 'pcs', 'color_hex': 'FF4DB6AC'},
      {'id': 'prod_19', 'name': 'Салат Цезар з куркою', 'barcode': '482000003003', 'category': 'Снеки та Їжа', 'price': 135.0, 'cost': 65.0, 'stock_quantity': 15.0, 'unit': 'pcs', 'color_hex': 'FF66BB6A'},
      {'id': 'prod_20', 'name': 'Бургер фірмовий з яловичиною', 'barcode': '482000003004', 'category': 'Снеки та Їжа', 'price': 165.0, 'cost': 80.0, 'stock_quantity': 15.0, 'unit': 'pcs', 'color_hex': 'FFFF8A65'},
      {'id': 'prod_21', 'name': 'Картопля фрі з сирним соусом', 'barcode': '482000003005', 'category': 'Снеки та Їжа', 'price': 70.0, 'cost': 25.0, 'stock_quantity': 45.0, 'unit': 'pcs', 'color_hex': 'FFFFEE58'},
      {'id': 'prod_22', 'name': 'Шоколадний батончик горіховий', 'barcode': '482000004001', 'category': 'Солодощі', 'price': 38.0, 'cost': 18.0, 'stock_quantity': 70.0, 'unit': 'pcs', 'color_hex': 'FF8D6E63'},
      {'id': 'prod_23', 'name': 'Печиво вівсяне з журавлиною', 'barcode': '482000004002', 'category': 'Солодощі', 'price': 35.0, 'cost': 15.0, 'stock_quantity': 50.0, 'unit': 'pcs', 'color_hex': 'FFDCE775'},
      {'id': 'prod_24', 'name': 'Горіховий мікс преміум 50г', 'barcode': '482000004003', 'category': 'Солодощі', 'price': 65.0, 'cost': 32.0, 'stock_quantity': 40.0, 'unit': 'pcs', 'color_hex': 'FFBCAAA4'},
    ];

    for (final p in richDemoProducts) {
      await db.insert('products', p, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Default open shift if none exists
    final shiftsCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM shifts')) ?? 0;
    if (shiftsCount == 0) {
      await db.insert('shifts', {
        'id': 'shift_init_1',
        'shift_number': 1,
        'cashier_id': 'usr_cashier_1',
        'cashier_name': 'Олена (Касир)',
        'opened_at': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
        'opening_cash': 500.0,
        'status': 'open',
      });
    }
  }

  Future<void> logAppEvent(String level, String tag, String message, [String? stackTrace]) async {
    final db = await database;
    await db.insert('app_logs', {
      'level': level,
      'tag': tag,
      'message': message,
      'stack_trace': stackTrace,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getRecentLogs({int limit = 100}) async {
    final db = await database;
    return await db.query('app_logs', orderBy: 'created_at DESC', limit: limit);
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
