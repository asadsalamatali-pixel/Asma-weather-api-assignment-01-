import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const CurrencyApp());
}

class CurrencyApp extends StatelessWidget {
  const CurrencyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const CurrencyConverter(),
    );
  }
}

class CurrencyConverter extends StatefulWidget {
  const CurrencyConverter({super.key});

  @override
  State<CurrencyConverter> createState() => _CurrencyConverterState();
}

class _CurrencyConverterState extends State<CurrencyConverter> {
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _longController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  final String openCageKey = "acec5b85b032453594726da2a936d289";
  final String exchangeRateKey = "872deb65ae58990e77ad196e";
  final String geminiKey = "AIzaSyDcFIxtHxRL-F9u5EbiTnvfhB_W3aP9ULU";

  String country = "Not detected";
  String currencyCode = "";
  String result = "";
  bool isLoading = false;

  Future<void> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        showMessage("Enable location services");
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        showMessage("Location permission denied");
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _latController.text = position.latitude.toString();
        _longController.text = position.longitude.toString();
      });
    } catch (e) {
      showMessage(e.toString());
    }
  }

  Future<void> processConversion() async {
    if (_latController.text.isEmpty ||
        _longController.text.isEmpty ||
        _amountController.text.isEmpty) {
      showMessage("Fill all fields");
      return;
    }

    setState(() {
      isLoading = true;
      result = "";
    });

    try {
      final geoUrl = Uri.parse(
        "https://api.opencagedata.com/geocode/v1/json?q=${_latController.text}+${_longController.text}&key=$openCageKey",
      );

      final geoResponse = await http.get(geoUrl);

      final geoData = jsonDecode(geoResponse.body);

      if (geoData["results"].isEmpty) {
        throw Exception("Location not found");
      }

      final components =
          geoData["results"][0]["components"];

      final currency =
          geoData["results"][0]["annotations"]["currency"];

      country = components["country"] ?? "Unknown";

      currencyCode = currency["iso_code"] ?? "";

      final amount =
          double.tryParse(_amountController.text);

      if (amount == null) {
        throw Exception("Invalid amount");
      }

      final exchangeUrl = Uri.parse(
        "https://v6.exchangerate-api.com/v6/$exchangeRateKey/pair/USD/$currencyCode/$amount",
      );

      final exchangeResponse =
          await http.get(exchangeUrl);

      final exchangeData =
          jsonDecode(exchangeResponse.body);

      final converted =
          exchangeData["conversion_result"];

      setState(() {
        result = "$converted $currencyCode";
      });
    } catch (e) {
      showMessage(e.toString());
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void openChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) => GeminiChatWidget(
        apiKey: geminiKey,
        country: country,
      ),
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _longController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Cloud Geo-Finance"),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openChat,
        backgroundColor: Colors.indigo,
        icon: const Icon(
          Icons.auto_awesome,
          color: Colors.white,
        ),
        label: const Text(
          "Ask AI",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Icon(
              Icons.currency_exchange,
              size: 100,
              color: Colors.indigo,
            ),
            const SizedBox(height: 15),
            const Text(
              "Location Based Currency Converter",
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: getCurrentLocation,
              icon: const Icon(Icons.my_location),
              label: const Text("Get My Location"),
              style: ElevatedButton.styleFrom(
                minimumSize:
                    const Size(double.infinity, 55),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _latController,
                    keyboardType:
                        TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Latitude",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _longController,
                    keyboardType:
                        TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Longitude",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: "USD Amount",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed:
                  isLoading ? null : processConversion,
              style: ElevatedButton.styleFrom(
                minimumSize:
                    const Size(double.infinity, 60),
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
              child: isLoading
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text(
                      "Convert Currency",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            const SizedBox(height: 40),
            const Divider(),
            const SizedBox(height: 15),
            Text(
              "Country: $country",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            if (result.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius:
                      BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    const Text(
                      "Converted Amount",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      result,
                      style: const TextStyle(
                        fontSize: 30,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class GeminiChatWidget extends StatefulWidget {
  final String apiKey;
  final String country;

  const GeminiChatWidget({
    super.key,
    required this.apiKey,
    required this.country,
  });

  @override
  State<GeminiChatWidget> createState() =>
      _GeminiChatWidgetState();
}

class _GeminiChatWidgetState
    extends State<GeminiChatWidget> {
  late GenerativeModel model;

  final TextEditingController _chatController =
      TextEditingController();

  final List<Map<String, String>> messages = [];

  bool isTyping = false;

  @override
  void initState() {
    super.initState();

    model = GenerativeModel(
      model: "gemini-1.5-flash",
      apiKey: widget.apiKey,
    );

    messages.add({
      "role": "AI",
      "text":
          "Hello! I see you are in ${widget.country}. Ask me anything."
    });
  }

  Future<void> sendMessage() async {
    final userText = _chatController.text.trim();

    if (userText.isEmpty) return;

    setState(() {
      messages.add({
        "role": "You",
        "text": userText,
      });

      isTyping = true;
    });

    _chatController.clear();

    try {
      final prompt = """
User country: ${widget.country}

You are a finance and travel assistant.

User message:
$userText
""";

      final response = await model.generateContent([
        Content.text(prompt),
      ]);

      setState(() {
        messages.add({
          "role": "AI",
          "text":
              response.text ??
                  "No response generated",
        });
      });
    } catch (e) {
      setState(() {
        messages.add({
          "role": "AI",
          "text": e.toString(),
        });
      });
    } finally {
      setState(() {
        isTyping = false;
      });
    }
  }

  Widget buildMessage(Map<String, String> message) {
    final bool isUser =
        message["role"] == "You";

    return Align(
      alignment:
          isUser
              ? Alignment.centerRight
              : Alignment.centerLeft,
      child: Container(
        margin:
            const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(14),
        constraints:
            const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color:
              isUser
                  ? Colors.indigo
                  : Colors.grey.shade200,
          borderRadius:
              BorderRadius.circular(15),
        ),
        child: Text(
          message["text"] ?? "",
          style: TextStyle(
            color:
                isUser
                    ? Colors.white
                    : Colors.black87,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom:
              MediaQuery.of(context)
                  .viewInsets
                  .bottom +
              15,
        ),
        height:
            MediaQuery.of(context).size.height *
            0.80,
        child: Column(
          children: [
            Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius:
                    BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              "Gemini AI Assistant",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  return buildMessage(
                    messages[index],
                  );
                },
              ),
            ),
            if (isTyping)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  "AI is typing...",
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatController,
                    decoration: InputDecoration(
                      hintText: "Ask something...",
                      filled: true,
                      fillColor:
                          Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(
                          30,
                        ),
                        borderSide:
                            BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 28,
                  backgroundColor:
                      Colors.indigo,
                  child: IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}