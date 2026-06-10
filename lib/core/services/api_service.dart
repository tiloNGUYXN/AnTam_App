import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  static Future<String> uploadImage(File image) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse("http://10.0.2.2:5000/predict"),
    );

    request.files.add(await http.MultipartFile.fromPath('file', image.path));

    var response = await request.send();
    var res = await http.Response.fromStream(response);

    var data = jsonDecode(res.body);
    return data['result'];
  }
}
