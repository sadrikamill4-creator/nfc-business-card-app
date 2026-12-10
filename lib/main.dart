import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ndef/ndef.dart' as ndef;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const NFCStudioApp());

class NFCStudioApp extends StatelessWidget {
  const NFCStudioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NFC Business Card Studio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFF0B1020),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF7C8CFF),
            brightness: Brightness.dark,
            surface: const Color(0xFF151D32),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF1A2540),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF2B3858))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF8997FF), width: 1.4)),
          ),
        ),
        home: const StudioHome(),
      );
}

class BusinessCard {
  BusinessCard({String? id, this.firstName = '', this.lastName = '', this.company = '', this.position = '', this.phone = '', this.email = '', this.website = '', this.profileUrl = '', this.address = '', this.bio = '', this.instagram = '', this.telegram = '', this.whatsapp = '', this.linkedin = '', this.facebook = '', this.tiktok = '', this.youtube = '', this.xTwitter = '', this.vk = '', this.photoPath = '', this.logoPath = '', this.template = 'midnight', this.accent = 0xFF7C8CFF, this.buttonStyle = 'rounded', DateTime? createdAt}) : createdAt = createdAt ?? DateTime.now(), id = id ?? const Uuid().v4();
  final String id;
  final DateTime createdAt;
  String firstName, lastName, company, position, phone, email, website, profileUrl, address, bio, instagram, telegram, whatsapp, linkedin, facebook, tiktok, youtube, xTwitter, vk, photoPath, logoPath, template;
  int accent;
  String buttonStyle;
  String get fullName => [firstName.trim(), lastName.trim()].where((s) => s.isNotEmpty).join(' ');
  String get displayName => fullName.isEmpty ? 'Новая визитка' : fullName;
  String get initials => fullName.trim().isEmpty ? 'N' : fullName.trim().split(RegExp(r'\s+')).take(2).map((e) => e[0].toUpperCase()).join();
  Map<String, dynamic> toJson() => {'id': id, 'firstName': firstName, 'lastName': lastName, 'company': company, 'position': position, 'phone': phone, 'email': email, 'website': website, 'profileUrl': profileUrl, 'address': address, 'bio': bio, 'instagram': instagram, 'telegram': telegram, 'whatsapp': whatsapp, 'linkedin': linkedin, 'facebook': facebook, 'tiktok': tiktok, 'youtube': youtube, 'xTwitter': xTwitter, 'vk': vk, 'photoPath': photoPath, 'logoPath': logoPath, 'template': template, 'accent': accent, 'buttonStyle': buttonStyle, 'createdAt': createdAt.toIso8601String()};
  factory BusinessCard.fromJson(Map<String, dynamic> j) => BusinessCard(id: j['id'], firstName: j['firstName'] ?? '', lastName: j['lastName'] ?? '', company: j['company'] ?? '', position: j['position'] ?? '', phone: j['phone'] ?? '', email: j['email'] ?? '', website: j['website'] ?? '', profileUrl: j['profileUrl'] ?? '', address: j['address'] ?? '', bio: j['bio'] ?? '', instagram: j['instagram'] ?? '', telegram: j['telegram'] ?? '', whatsapp: j['whatsapp'] ?? '', linkedin: j['linkedin'] ?? '', facebook: j['facebook'] ?? '', tiktok: j['tiktok'] ?? '', youtube: j['youtube'] ?? '', xTwitter: j['xTwitter'] ?? '', vk: j['vk'] ?? '', photoPath: j['photoPath'] ?? '', logoPath: j['logoPath'] ?? '', template: j['template'] ?? 'midnight', accent: j['accent'] ?? 0xFF7C8CFF, buttonStyle: j['buttonStyle'] ?? 'rounded', createdAt: j['createdAt'] != null ? DateTime.parse(j['createdAt']) : null);
  String get vcard {
    String esc(String s) => s.replaceAll('\\', r'\\').replaceAll(';', r'\;').replaceAll(',', r'\,').replaceAll('\n', r'\n');
    final lines = <String>['BEGIN:VCARD', 'VERSION:3.0', 'FN:${esc(displayName)}'];
    if (firstName.isNotEmpty || lastName.isNotEmpty) lines.add('N:${esc(lastName)};${esc(firstName)};;;');
    if (company.isNotEmpty) lines.add('ORG:${esc(company)}');
    if (position.isNotEmpty) lines.add('TITLE:${esc(position)}');
    if (phone.isNotEmpty) lines.add('TEL;TYPE=CELL:${esc(phone)}');
    if (email.isNotEmpty) lines.add('EMAIL;TYPE=INTERNET:${esc(email)}');
    if (website.isNotEmpty) lines.add('URL:${esc(_webUrl(website))}');
    final socials = <String, String>{'telegram': telegram.isEmpty ? '' : 'https://t.me/${telegram.replaceAll('@', '').replaceAll('https://t.me/', '')}', 'instagram': instagram.isEmpty ? '' : 'https://instagram.com/${instagram.replaceAll('@', '').replaceAll('https://instagram.com/', '')}', 'whatsapp': whatsapp.isEmpty ? '' : 'https://wa.me/${whatsapp.replaceAll(RegExp(r'[^0-9]'), '')}', 'linkedin': linkedin, 'facebook': facebook, 'tiktok': tiktok, 'youtube': youtube, 'x': xTwitter, 'vk': vk};
    socials.forEach((network, value) { if (value.trim().isNotEmpty) { final url = _webUrl(value); lines.add('URL:${esc(url)}'); lines.add('X-SOCIALPROFILE;TYPE=${network.toUpperCase()}:${esc(url)}'); } });
    if (address.isNotEmpty) lines.add('ADR;TYPE=WORK:;;${esc(address)};;;;');
    if (bio.isNotEmpty) lines.add('NOTE:${esc(bio)}');
    lines.add('END:VCARD');
    return '${lines.join('\r\n')}\r\n';
  }
  String _webUrl(String value) => value.startsWith('http://') || value.startsWith('https://') ? value : 'https://$value';
  String get textSummary => [displayName, company, position, phone, email, website, profileUrl, address, bio].where((s) => s.trim().isNotEmpty).join('\n');
  String get profileHtml {
    String h(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('\"', '&quot;').replaceAll("'", '&#39;');
    final links = <String>[];
    final photoData = photoPath.isNotEmpty && File(photoPath).existsSync() ? 'data:image/jpeg;base64,${base64Encode(File(photoPath).readAsBytesSync())}' : '';
    final pageBackground = template == 'minimal' ? '#f2f4f8' : template == 'gradient' ? '#21143d' : '#0b1020';
    final pageText = template == 'minimal' ? '#182033' : '#f5f7ff';
    final panelBackground = template == 'minimal' ? '#ffffff' : '#202b49';
    if (phone.isNotEmpty) links.add('<a href=\"tel:${h(phone)}\">Позвонить</a>');
    if (email.isNotEmpty) links.add('<a href=\"mailto:${h(email)}\">Написать</a>');
    if (website.isNotEmpty) { final w = website.startsWith('http') ? website : 'https://$website'; links.add('<a href=\"${h(w)}\">Сайт</a>'); }
    if (instagram.isNotEmpty) { final i = instagram.replaceAll('@', ''); links.add('<a href=\"https://instagram.com/${h(i)}\">Instagram</a>'); }
    if (telegram.isNotEmpty) { final t = telegram.replaceAll('@', '').replaceAll('https://t.me/', ''); links.add('<a href=\"https://t.me/${h(t)}\">Telegram</a>'); }
    final socialLinks = <String, String>{'WhatsApp': whatsapp.isEmpty ? '' : 'https://wa.me/${whatsapp.replaceAll(RegExp(r'[^0-9]'), '')}', 'LinkedIn': linkedin, 'Facebook': facebook, 'TikTok': tiktok, 'YouTube': youtube, 'X': xTwitter, 'VK': vk};
    socialLinks.forEach((label, value) { if (value.trim().isNotEmpty) links.add('<a href=\"${h(_webUrl(value))}\">$label</a>'); });
    return '''<!doctype html><html lang=\"ru\"><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>${h(displayName)} — визитка</title><style>*{box-sizing:border-box}body{margin:0;background:$pageBackground;color:$pageText;font:16px system-ui;display:grid;min-height:100vh;place-items:center;padding:22px}.card{width:min(100%,480px);padding:32px;border-radius:28px;background:$panelBackground;border:1px solid #34415f;box-shadow:0 24px 80px #0008}.avatar-img{width:76px;height:76px;border-radius:24px;object-fit:cover}.avatar{width:76px;height:76px;border-radius:24px;background:#${accent.toRadixString(16).padLeft(8, '0').substring(2)};display:grid;place-items:center;color:#101526;font-size:25px;font-weight:800}.name{font-size:30px;font-weight:800;margin:22px 0 4px}.muted{color:#b7c1d9}.bio{line-height:1.6;margin:22px 0}.links{display:flex;flex-wrap:wrap;gap:10px}.links a{padding:12px 16px;border-radius:14px;background:#${accent.toRadixString(16).padLeft(8, '0').substring(2)};color:#101526;text-decoration:none;font-weight:700}.details{line-height:1.8;color:#dce3f5;margin-top:20px}</style><body><main class=\"card\">${photoData.isEmpty ? "<div class=\"avatar\">${h(initials)}</div>" : "<img class=\"avatar-img\" src=\"$photoData\" alt=\"Фото профиля\">"}<div class=\"name\">${h(displayName)}</div><div class=\"muted\">${h([position, company].where((s) => s.isNotEmpty).join(' · '))}</div><p class=\"bio\">${h(bio)}</p><div class=\"links\">${links.join('')}</div><div class=\"details\">${phone.isEmpty ? '' : 'Телефон: ${h(phone)}<br>'}${email.isEmpty ? '' : 'E-mail: ${h(email)}<br>'}${address.isEmpty ? '' : 'Адрес: ${h(address)}'}</div></main></body></html>''';
  }
}

class CardStore {
  static const _key = 'nfc_studio_cards_v1';
  Future<List<BusinessCard>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return [];
    try { return (jsonDecode(raw) as List).map((e) => BusinessCard.fromJson(Map<String, dynamic>.from(e))).toList(); } catch (_) { return []; }
  }
  Future<void> save(List<BusinessCard> cards) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(cards.map((e) => e.toJson()).toList()));
  }
}

class StudioHome extends StatefulWidget {
  const StudioHome({super.key});
  @override
  State<StudioHome> createState() => _StudioHomeState();
}

class _StudioHomeState extends State<StudioHome> {
  final store = CardStore();
  List<BusinessCard> cards = [];
  List<BusinessCard> filteredCards = [];
  bool loading = true;
  int tab = 0;
  String searchQuery = '';
  String sortBy = 'date';

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { 
    cards = await store.load(); 
    _filterAndSort();
    if (mounted) setState(() => loading = false); 
  }
  Future<void> _save() async => store.save(cards);
  Future<void> _edit([BusinessCard? card]) async {
    final result = await Navigator.push<BusinessCard>(context, MaterialPageRoute(builder: (_) => CardEditor(card: card)));
    if (result == null) return;
    setState(() { 
      final i = cards.indexWhere((e) => e.id == result.id); 
      if (i < 0) { cards.insert(0, result); } else { cards[i] = result; } 
    });
    await _save();
    _filterAndSort();
  }
  Future<void> _delete(BusinessCard card) async {
    setState(() => cards.removeWhere((e) => e.id == card.id)); 
    await _save();
    _filterAndSort();
  }

  void _filterAndSort() {
    setState(() {
      if (searchQuery.isEmpty) {
        filteredCards = List.from(cards);
      } else {
        filteredCards = cards.where((c) => 
          c.displayName.toLowerCase().contains(searchQuery.toLowerCase()) ||
          c.company.toLowerCase().contains(searchQuery.toLowerCase())
        ).toList();
      }

      if (sortBy == 'date') {
        filteredCards.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else if (sortBy == 'name') {
        filteredCards.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      }
    });
  }

  Future<void> _exportJson() async {
    try {
      final jsonString = jsonEncode(cards.map((e) => e.toJson()).toList());
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/business-cards-backup.json');
      await file.writeAsString(jsonString, encoding: utf8, flush: true);
      await SharePlus.instance.share(ShareParams(text: 'Резервная копия визиток', files: [XFile(file.path)]));
    } catch (e) {
      _message('Ошибка экспорта: $e');
    }
  }

  Future<void> _importJson() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json'], withData: true);
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final raw = file.bytes != null ? utf8.decode(file.bytes!, allowMalformed: true) : await File(file.path!).readAsString();
      
      final List<dynamic> data = jsonDecode(raw);
      final importedCards = data.map((e) => BusinessCard.fromJson(Map<String, dynamic>.from(e))).toList();
      
      if (importedCards.isEmpty) { _message('В файле нет визиток.'); return; }
      
      setState(() {
        for (final newCard in importedCards) {
          final existingIndex = cards.indexWhere((c) => c.id == newCard.id);
          if (existingIndex >= 0) {
            cards[existingIndex] = newCard;
          } else {
            cards.add(newCard);
          }
        }
      });
      
      await _save();
      _filterAndSort();
      _message('Импортировано ${importedCards.length} визиток!');
    } catch (e) {
      _message('Ошибка импорта: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('NFC BUSINESS CARD', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1, fontSize: 15)),
      actions: [
        IconButton(tooltip: 'Экспорт JSON', onPressed: _exportJson, icon: const Icon(Icons.download)),
        IconButton(tooltip: 'Импорт JSON', onPressed: _importJson, icon: const Icon(Icons.upload_file)),
        IconButton(tooltip: 'Импорт vCard', onPressed: _importVCard, icon: const Icon(Icons.file_open)),
        IconButton(tooltip: 'Инструкция', onPressed: () => _showInfo(context), icon: const Icon(Icons.help_outline))
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Создать визитку')),
    body: loading ? const Center(child: CircularProgressIndicator()) : cards.isEmpty ? _empty() : Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Поиск по имени или компании...',
                    prefixIcon: const Icon(Icons.search),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    filled: true,
                    fillColor: const Color(0xFF1A2540),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                  onChanged: (value) {
                    searchQuery = value;
                    _filterAndSort();
                  },
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (value) {
                  sortBy = value;
                  _filterAndSort();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'date', child: Text('По дате (новые сверху)')),
                  PopupMenuItem(value: 'name', child: Text('По алфавиту')),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
            const Text('Твоя цифровая идентичность', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6), 
            Text('Создавай брендированные профили и записывай их на NFC-карты.', style: TextStyle(color: Colors.white.withValues(alpha: .65))),
            const SizedBox(height: 22),
            Row(children: [
              const Text('МОИ ВИЗИТКИ', style: TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.bold)), 
              const Spacer(), 
              Text('${filteredCards.length} шт.', style: const TextStyle(color: Colors.white54))
            ]),
            const SizedBox(height: 12),
            ...filteredCards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 14), child: _CardTile(card: c, onTap: () => _edit(c), onWrite: () => _write(c), onRead: _read, onDelete: () => _delete(c)))),
            const SizedBox(height: 10),
            _featureStrip(),
          ]),
        ),
      ],
    ),
  );
  Widget _empty() => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 92, height: 92, decoration: BoxDecoration(color: const Color(0xFF202B49), borderRadius: BorderRadius.circular(28)), child: const Icon(Icons.contactless, size: 46, color: Color(0xFF9AA7FF))), const SizedBox(height: 22), const Text('Создай первую визитку', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 8), const Text('Добавь контакты, ссылки и описание компании. Затем можно записать ссылку на профиль на NFC-метку.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)), const SizedBox(height: 20), FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Создать визитку'))])));
  Widget _featureStrip() => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF151D32), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF2B3858))), child: const Row(children: [Icon(Icons.verified_user_outlined, color: Color(0xFF9AA7FF)), SizedBox(width: 12), Expanded(child: Text('Данные хранятся локально на устройстве. Публичная ссылка нужна только для открытия полного профиля по NFC.', style: TextStyle(fontSize: 12, color: Colors.white70)))]));

  Future<void> _importVCard() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['vcf'], withData: true);
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final raw = file.bytes != null ? utf8.decode(file.bytes!, allowMalformed: true) : await File(file.path!).readAsString();
      final imported = _parseVCard(raw);
      if (imported.fullName.isEmpty && imported.phone.isEmpty && imported.email.isEmpty) { _message('Не удалось распознать контакт в этом VCF-файле.'); return; }
      if (!mounted) return;
      await _edit(imported);
      _message('Контакт импортирован. Проверь данные и сохрани визитку.');
    } catch (e) { _message('Ошибка импорта vCard: $e'); }
  }

  BusinessCard _parseVCard(String source) {
    final unfolded = source.replaceAll(RegExp(r'\r?\n[ \t]'), '');
    final lines = unfolded.replaceAll('\r', '\n').split('\n');
    String unescape(String value) {
      const slashPlaceholder = '\u0000';
      return value
          .replaceAll(r'\\', slashPlaceholder)
          .replaceAll(r'\n', '\n')
          .replaceAll(r'\N', '\n')
          .replaceAll(r'\,', ',')
          .replaceAll(r'\;', ';')
          .replaceAll(slashPlaceholder, '\\')
          .trim();
    }

    final values = <String, String>{};
    final social = <String, String>{};
    for (final line in lines) {
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      final propertyAndParams = line.substring(0, colon).split(';');
      final property = propertyAndParams.first.split('.').last.toUpperCase();
      final value = unescape(line.substring(colon + 1));
      if (value.isEmpty) continue;
      values.putIfAbsent(property, () => value);

      if (property == 'X-SOCIALPROFILE') {
        String? network;
        for (final param in propertyAndParams.skip(1)) {
          final pair = param.split('=');
          if (pair.length > 1 && pair.first.toUpperCase() == 'TYPE') {
            network = pair.skip(1).join('=').replaceAll(RegExp(r'[^A-Z0-9]'), '').toUpperCase();
          }
        }
        if (network != null) social[network] = value;
      }
    }

    final n = (values['N'] ?? ';;;;').split(';');
    final formatted = (values['FN'] ?? '').trim();
    final nameParts = formatted.isEmpty ? <String>[] : formatted.split(RegExp(r'\s+'));
    final card = BusinessCard(
      firstName: n.length > 1 && n[1].isNotEmpty ? n[1] : (nameParts.isNotEmpty ? nameParts.first : ''),
      lastName: n.isNotEmpty && n[0].isNotEmpty ? n[0] : (nameParts.length > 1 ? nameParts.skip(1).join(' ') : ''),
      company: values['ORG'] ?? '',
      position: values['TITLE'] ?? '',
      phone: values['TEL'] ?? '',
      email: values['EMAIL'] ?? '',
      website: values['URL'] ?? '',
      address: values['ADR'] ?? '',
      bio: values['NOTE'] ?? '',
    );
    card.telegram = social['TELEGRAM'] ?? '';
    card.instagram = social['INSTAGRAM'] ?? '';
    card.whatsapp = social['WHATSAPP'] ?? '';
    card.linkedin = social['LINKEDIN'] ?? '';
    card.facebook = social['FACEBOOK'] ?? '';
    card.tiktok = social['TIKTOK'] ?? '';
    card.youtube = social['YOUTUBE'] ?? '';
    card.xTwitter = social['X'] ?? social['TWITTER'] ?? '';
    card.vk = social['VK'] ?? '';
    return card;
  }

  Future<void> _write(BusinessCard card) async {
    final url = _normalizeUrl(card.profileUrl);
    if (url == null) { _message('Для NFC-визитки добавь публичную ссылку на профиль. NFC-метка должна вести на страницу, доступную другим людям.'); return; }
    try {
      final availability = await FlutterNfcKit.nfcAvailability;
      if (availability != NFCAvailability.available) { _message('NFC недоступен. Проверь, поддерживает ли телефон NFC и включена ли эта функция.'); return; }
      if (!mounted) return;
      _message('Поднеси NFC-карту к задней панели телефона…');
      final tag = await FlutterNfcKit.poll(timeout: const Duration(seconds: 25), iosAlertMessage: 'Поднесите iPhone к NFC-метке');
      if (tag.ndefAvailable != true) { await FlutterNfcKit.finish(iosAlertMessage: 'Метка не поддерживает NDEF'); _message('Эта метка не поддерживает NDEF. Используй совместимую NTAG213/215/216.'); return; }
      if (tag.ndefWritable != true) { await FlutterNfcKit.finish(iosAlertMessage: 'Метка защищена от записи'); _message('Метка доступна только для чтения или заблокирована.'); return; }
      final record = ndef.UriRecord.fromString(url);
      final bytes = ndef.encodeNdefMessage([record]);
      final max = tag.ndefCapacity ?? 0;
      if (max > 0 && bytes.length > max) { await FlutterNfcKit.finish(); _message('Ссылка не помещается на метку (${bytes.length} байт из $max).'); return; }
      await FlutterNfcKit.writeNDEFRecords([record]);
      final check = await FlutterNfcKit.readNDEFRecords(cached: false);
      final ok = check.any((r) => r.toString().contains(url));
      await FlutterNfcKit.finish(iosAlertMessage: ok ? 'Запись проверена' : 'Запись завершена');
      _message(ok ? 'Готово! Ссылка записана и проверена.' : 'Запись выполнена. Проверь метку повторным чтением.');
    } catch (e) { try { await FlutterNfcKit.finish(); } catch (_) {} _message('Не удалось записать NFC: ${e.toString()}'); }
  }
  Future<void> _read() async {
    try {
      final a = await FlutterNfcKit.nfcAvailability;
      if (a != NFCAvailability.available) { _message('NFC недоступен на этом устройстве.'); return; }
      if (!mounted) return;
      _message('Поднеси NFC-метку к телефону…');
      final tag = await FlutterNfcKit.poll(timeout: const Duration(seconds: 25), iosAlertMessage: 'Поднесите метку для чтения');
      if (tag.ndefAvailable != true) { await FlutterNfcKit.finish(); _message('На метке нет NDEF-данных.'); return; }
      final records = await FlutterNfcKit.readNDEFRecords(cached: false);
      final content = records.map((r) => r.toString()).join('\n');
      await FlutterNfcKit.finish(iosAlertMessage: 'Чтение завершено');
      if (mounted) showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Содержимое NFC'), content: SelectableText(content.isEmpty ? 'Пустая метка' : content), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть'))]));
    } catch (e) { try { await FlutterNfcKit.finish(); } catch (_) {} _message('Ошибка чтения: $e'); }
  }
  String? _normalizeUrl(String s) { if (s.trim().isEmpty) return null; var v = s.trim(); if (!v.startsWith('https://') && !v.startsWith('http://')) v = 'https://$v'; final u = Uri.tryParse(v); return u != null && u.hasAuthority && u.host.contains('.') ? u.toString() : null; }
  void _message(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 5))); }
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.card, required this.onTap, required this.onWrite, required this.onRead, required this.onDelete});
  final BusinessCard card; final VoidCallback onTap, onWrite, onRead, onDelete;
  @override
  Widget build(BuildContext context) {
    final color = Color(card.accent);
    final borderRadius = card.buttonStyle == 'square' ? BorderRadius.circular(4) : BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(color: const Color(0xFF151D32), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF2B3858))), 
      child: Column(
        children: [
          InkWell(
            onTap: onTap, 
            borderRadius: BorderRadius.circular(22), 
            child: Container(
              width: double.infinity, 
              padding: const EdgeInsets.all(18), 
              decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withValues(alpha: .32), const Color(0xFF151D32)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(22)), 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Row(children: [
                    Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)), 
                      child: card.logoPath.isNotEmpty && File(card.logoPath).existsSync() 
                        ? ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(File(card.logoPath), width: 48, height: 48, fit: BoxFit.cover)) 
                        : Text(card.initials, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18))
                    ), 
                    const Spacer(), 
                    const Icon(Icons.nfc, color: Colors.white70), 
                    const SizedBox(width: 5), 
                    const Text('DIGITAL CARD', style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: Colors.white70))
                  ]), 
                  const SizedBox(height: 18), 
                  Text(card.displayName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), 
                  if (card.position.isNotEmpty || card.company.isNotEmpty) Text([card.position, card.company].where((s) => s.isNotEmpty).join(' · '), style: const TextStyle(color: Colors.white70)), 
                  if (card.profileUrl.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(card.profileUrl, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12))),
                  Row(
                    children: [
                      if (card.telegram.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8, right: 8), child: Icon(Icons.send, size: 16, color: Colors.blue)),
                      if (card.whatsapp.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8, right: 8), child: Icon(Icons.chat, size: 16, color: Colors.green)),
                      if (card.instagram.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8, right: 8), child: Icon(Icons.camera_alt, size: 16, color: Colors.pink)),
                    ],
                  )
                ]
              )
            )
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), 
            child: Row(
              children: [
                Expanded(child: FilledButton.icon(onPressed: onWrite, style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: borderRadius)), icon: const Icon(Icons.contactless, size: 18), label: const Text('Записать NFC'))), 
                const SizedBox(width: 8), 
                IconButton(tooltip: 'QR-код', onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: const Text('QR-код визитки'), content: SizedBox(width: 230, child: QrImageView(data: BusinessCard.fromJson({...card.toJson(), 'profileUrl': '', 'website': ''}).vcard, backgroundColor: Colors.white, padding: const EdgeInsets.all(12))), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть'))])), icon: const Icon(Icons.qr_code_2)), 
                PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') onTap(); if (v == 'read') onRead(); if (v == 'delete') onDelete(); if (v == 'share') SharePlus.instance.share(ShareParams(text: '${card.displayName}\n${card.textSummary}\n${card.vcard}')); if (v == 'html') _shareHtml(card); if (v == 'vcf') _shareVCard(card); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Редактировать')), PopupMenuItem(value: 'read', child: Text('Прочитать NFC')), PopupMenuItem(value: 'share', child: Text('Поделиться контактом')), PopupMenuItem(value: 'vcf', child: Text('Экспорт файла vCard (.vcf)')), PopupMenuItem(value: 'html', child: Text('Экспорт HTML-профиля')), PopupMenuItem(value: 'delete', child: Text('Удалить'))])
              ]
            )
          )
        ]
      )
    );
  }
}

class CardEditor extends StatefulWidget {
  const CardEditor({super.key, this.card});
  final BusinessCard? card;
  @override
  State<CardEditor> createState() => _CardEditorState();
}

class _CardEditorState extends State<CardEditor> {
  late BusinessCard card;
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  final specs = const [
    ('firstName', 'Имя', Icons.person_outline), ('lastName', 'Фамилия', Icons.person_outline), ('company', 'Компания / бренд', Icons.business_outlined), ('position', 'Должность', Icons.badge_outlined), ('phone', 'Телефон', Icons.phone_outlined), ('email', 'E-mail', Icons.mail_outline), ('website', 'Сайт компании', Icons.language), ('address', 'Адрес', Icons.location_on_outlined), ('instagram', 'Instagram', Icons.camera_alt_outlined), ('telegram', 'Telegram (@username или ссылка)', Icons.send_outlined), ('whatsapp', 'WhatsApp (номер с кодом страны)', Icons.chat), ('linkedin', 'LinkedIn (ссылка)', Icons.work_outline), ('facebook', 'Facebook (ссылка)', Icons.facebook), ('tiktok', 'TikTok (ссылка)', Icons.music_note), ('youtube', 'YouTube (ссылка)', Icons.play_circle_outline), ('xTwitter', 'X / Twitter (ссылка)', Icons.alternate_email), ('vk', 'ВКонтакте (ссылка)', Icons.public), ('bio', 'О себе / описание компании', Icons.notes),
  ];
  @override
  void initState() { super.initState(); card = widget.card == null ? BusinessCard() : BusinessCard.fromJson(widget.card!.toJson()); for (final s in specs) { final key = s.$1; fields[key] = TextEditingController(text: _value(key)); } fields['profileUrl'] = TextEditingController(text: card.profileUrl); fields.putIfAbsent('adminToken', () => TextEditingController()); }
  String _value(String k) { switch (k) { case 'firstName': return card.firstName; case 'lastName': return card.lastName; case 'company': return card.company; case 'position': return card.position; case 'phone': return card.phone; case 'email': return card.email; case 'website': return card.website; case 'profileUrl': return card.profileUrl; case 'address': return card.address; case 'instagram': return card.instagram; case 'telegram': return card.telegram; case 'whatsapp': return card.whatsapp; case 'linkedin': return card.linkedin; case 'facebook': return card.facebook; case 'tiktok': return card.tiktok; case 'youtube': return card.youtube; case 'xTwitter': return card.xTwitter; case 'vk': return card.vk; case 'bio': return card.bio; default: return ''; } }
  void _sync() { card.firstName = fields['firstName']!.text.trim(); card.lastName = fields['lastName']!.text.trim(); card.company = fields['company']!.text.trim(); card.position = fields['position']!.text.trim(); card.phone = fields['phone']!.text.trim(); card.email = fields['email']!.text.trim(); card.website = fields['website']!.text.trim(); card.profileUrl = fields['profileUrl']!.text.trim(); card.address = fields['address']!.text.trim(); card.instagram = fields['instagram']!.text.trim(); card.telegram = fields['telegram']!.text.trim(); card.whatsapp = fields['whatsapp']!.text.trim(); card.linkedin = fields['linkedin']!.text.trim(); card.facebook = fields['facebook']!.text.trim(); card.tiktok = fields['tiktok']!.text.trim(); card.youtube = fields['youtube']!.text.trim(); card.xTwitter = fields['xTwitter']!.text.trim(); card.vk = fields['vk']!.text.trim(); card.bio = fields['bio']!.text.trim(); }
  @override
  void dispose() { for (final c in fields.values) { c.dispose(); } super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.card == null ? 'Новая визитка' : 'Редактор визитки'), actions: [TextButton(onPressed: _save, child: const Text('СОХРАНИТЬ'))]), body: Form(key: form, child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
    const Text('Профиль компании', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)), const SizedBox(height: 6), const Text('Заполни данные, которые увидят клиенты.', style: TextStyle(color: Colors.white60)), const SizedBox(height: 18),
    Row(
      children: [
        Expanded(child: _photoPicker()),
        const SizedBox(width: 12),
        Expanded(child: _logoPicker()),
      ],
    ),
    const SizedBox(height: 14), _preview(), const SizedBox(height: 22),
    _tokenField(),
    const SizedBox(height: 12),
    const Text('КОНТАКТЫ И БРЕНД', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12)), const SizedBox(height: 12),
    ...specs.map((s) => Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(controller: fields[s.$1], maxLines: s.$1 == 'bio' ? 4 : 1, keyboardType: s.$1 == 'email' ? TextInputType.emailAddress : s.$1 == 'phone' ? TextInputType.phone : TextInputType.text, decoration: InputDecoration(labelText: s.$2, prefixIcon: Icon(s.$3)), validator: null))),
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: fields['profileUrl'],
              decoration: const InputDecoration(
                labelText: 'Публичная ссылка на профиль *',
                prefixIcon: Icon(Icons.link),
                helperText: 'Ссылка на сайт (https://...)',
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () {
              final link = fields['profileUrl']?.text ?? '';
              if (link.isNotEmpty) {
                Clipboard.setData(ClipboardData(text: link));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ссылка скопирована!')));
              }
            },
          ),
        ],
      ),
    ),
    const SizedBox(height: 8), const Text('ШАБЛОН ВИЗИТКИ', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12)), const SizedBox(height: 10), DropdownButtonFormField<String>(initialValue: card.template, decoration: const InputDecoration(labelText: 'Стиль оформления'), items: const [DropdownMenuItem(value: 'midnight', child: Text('Midnight — тёмный')), DropdownMenuItem(value: 'minimal', child: Text('Minimal — минимализм')), DropdownMenuItem(value: 'gradient', child: Text('Gradient — градиент')), DropdownMenuItem(value: 'neon', child: Text('Neon — неон')), DropdownMenuItem(value: 'nature', child: Text('Nature — природа')), DropdownMenuItem(value: 'retro', child: Text('Retro — ретро'))], onChanged: (v) => setState(() => card.template = v ?? 'midnight')), const SizedBox(height: 16),
    const Text('ФОРМА КНОПОК', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12)), const SizedBox(height: 10), DropdownButtonFormField<String>(initialValue: card.buttonStyle, decoration: const InputDecoration(labelText: 'Форма кнопок'), items: const [DropdownMenuItem(value: 'rounded', child: Text('Круглые')), DropdownMenuItem(value: 'square', child: Text('Квадратные'))], onChanged: (v) => setState(() => card.buttonStyle = v ?? 'rounded')), const SizedBox(height: 16),
    const Text('ЦВЕТ БРЕНДА', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12)), const SizedBox(height: 12), Wrap(spacing: 12, children: [0xFF7C8CFF, 0xFF55D6BE, 0xFFFFB86B, 0xFFFF7A90, 0xFFC49BFF, 0xFF72C8FF].map((v) => InkWell(onTap: () => setState(() => card.accent = v), child: Container(width: 38, height: 38, decoration: BoxDecoration(color: Color(v), shape: BoxShape.circle, border: Border.all(color: card.accent == v ? Colors.white : Colors.transparent, width: 3))))).toList()),
    const SizedBox(height: 24), FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('Сохранить визитку')),
  ])));
  Widget _photoPicker() => OutlinedButton.icon(onPressed: () async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1200);
    if (image != null && mounted) {
      final dir = await getApplicationDocumentsDirectory();
      final ext = image.path.contains('.') ? image.path.substring(image.path.lastIndexOf('.')) : '.jpg';
      final stored = await File(image.path).copy('${dir.path}/photo_${card.id}$ext');
      setState(() => card.photoPath = stored.path);
    }
  }, icon: const Icon(Icons.add_a_photo_outlined), label: Text(card.photoPath.isEmpty ? 'Фото человека' : 'Изменить фото'));

  Widget _logoPicker() => OutlinedButton.icon(onPressed: () async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1200);
    if (image != null && mounted) {
      final dir = await getApplicationDocumentsDirectory();
      final ext = image.path.contains('.') ? image.path.substring(image.path.lastIndexOf('.')) : '.jpg';
      final stored = await File(image.path).copy('${dir.path}/logo_${card.id}$ext');
      setState(() => card.logoPath = stored.path);
    }
  }, icon: const Icon(Icons.business), label: Text(card.logoPath.isEmpty ? 'Логотип компании' : 'Изменить логотип'));

  Widget _tokenField() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: fields.putIfAbsent('adminToken', () => TextEditingController()),
            decoration: const InputDecoration(
              labelText: 'ADMIN_TOKEN (для синхронизации)',
              prefixIcon: Icon(Icons.key),
              helperText: 'Введите пароль от Cloudflare',
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.paste),
          onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            final savedToken = prefs.getString('saved_admin_token') ?? '';
            if (savedToken.isNotEmpty) {
              fields['adminToken']!.text = savedToken;
            }
          },
        ),
      ],
    ),
  );

  Widget _preview() => AnimatedBuilder(animation: Listenable.merge(fields.values), builder: (_, __) { final name = [fields['firstName']!.text, fields['lastName']!.text].where((s) => s.isNotEmpty).join(' '); return Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(card.accent).withValues(alpha: .38), const Color(0xFF18223B)]), borderRadius: BorderRadius.circular(22), border: Border.all(color: Color(card.accent).withValues(alpha: .55))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [
    CircleAvatar(radius: 25, backgroundColor: Color(card.accent), 
      backgroundImage: card.logoPath.isNotEmpty && File(card.logoPath).existsSync() ? FileImage(File(card.logoPath)) : 
                       (card.photoPath.isNotEmpty && File(card.photoPath).existsSync() ? FileImage(File(card.photoPath)) : null), 
      child: (card.logoPath.isEmpty && card.photoPath.isEmpty) ? Text(name.isEmpty ? 'N' : name[0].toUpperCase(), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)) : null
    ), 
    const Spacer(), 
    const Icon(Icons.nfc)
  ]), const SizedBox(height: 18), Text(name.isEmpty ? 'Твоё имя' : name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), Text([fields['position']!.text, fields['company']!.text].where((s) => s.isNotEmpty).join(' · ').isEmpty ? 'Должность · Компания' : [fields['position']!.text, fields['company']!.text].where((s) => s.isNotEmpty).join(' · '), style: const TextStyle(color: Colors.white70)), const SizedBox(height: 12), Text(fields['profileUrl']!.text.isEmpty ? 'Ссылка на профиль появится здесь' : fields['profileUrl']!.text, style: TextStyle(color: Color(card.accent), fontSize: 12))])); });

  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    _sync();
    if (card.fullName.isEmpty && card.company.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Укажи имя или название компании.'))); return; }

    final token = fields['adminToken']?.text.trim() ?? '';
    if (token.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_admin_token', token);

      try {
        // 1. Узнаем IP через Яндекс.DNS (обходим блокировку)
        final dohResponse = await http.get(
          Uri.parse('https://common.dot.dns.yandex.net/dns-query?name=nfc-card.shop&type=A'),
          headers: {'Accept': 'application/dns-json'},
        );

        final dohData = jsonDecode(dohResponse.body);
        final answers = dohData['Answer'] as List?;
        final ipAddress = answers?.firstWhere((r) => r['type'] == 1, orElse: () => null)?['data'];

        if (ipAddress == null) {
          throw Exception('Яндекс.DNS не вернул IP-адрес');
        }

        // 2. Отправляем данные на сайт по IP, но с заголовком Host
        final apiUrl = 'https://$ipAddress/api/cards/${card.id}';
        final response = await http.post(
          Uri.parse(apiUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Host': 'nfc-card.shop', // Говорим Cloudflare, что это запрос к нашему домену
          },
          body: jsonEncode(card.toJson()),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          card.profileUrl = data['url'];
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Успех! Ссылка: ${card.profileUrl}')));
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка сайта: ${response.body}')));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка сети: $e')));
      }
    }

    if (mounted) Navigator.pop(context, card);
  }
}

Future<void> _shareVCard(BusinessCard card) async {
  try {
    final dir = await getTemporaryDirectory();
    final safe = card.displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9а-я]+', caseSensitive: false), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final file = File('${dir.path}/${safe.isEmpty ? 'business-card' : safe}.vcf');
    await file.writeAsString(card.vcard, encoding: utf8, flush: true);
    await SharePlus.instance.share(ShareParams(text: 'Контакт ${card.displayName} — файл vCard', files: [XFile(file.path, mimeType: 'text/vcard')]));
  } catch (_) { }
}

Future<void> _shareHtml(BusinessCard card) async {
  try {
    final dir = await getTemporaryDirectory();
    final safe = card.displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9а-я]+', caseSensitive: false), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final file = File('${dir.path}/${safe.isEmpty ? 'business-card' : safe}.html');
    await file.writeAsString(card.profileHtml, encoding: utf8);
    await SharePlus.instance.share(ShareParams(text: 'HTML-профиль визитки. Размести файл на публичном HTTPS-хостинге и вставь полученную ссылку в поле «Публичная ссылка на профиль».', files: [XFile(file.path)]));
  } catch (e) { }
}

void _showInfo(BuildContext context) => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const Padding(padding: EdgeInsets.all(22), child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Как это работает', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), SizedBox(height: 12), Text('1. Создай карточку и заполни контакты.\n2. Добавь публичный HTTPS-адрес страницы профиля.\n3. Нажми «Записать NFC» и приложи совместимую NDEF-метку к телефону.\n4. Проверь запись чтением.\n\nДля iPhone требуется устройство с NFC и разрешение NFC Tag Reading в настройках сборки. Для Android включи NFC в настройках телефона.\n\nВажно: приложение пока хранит профили локально. Публичную страницу нужно разместить на своём сайте или хостинге; само приложение не создаёт облачный сервер.'), SizedBox(height: 18)]))));
