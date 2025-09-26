import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:provider/provider.dart';
import '../../services/ai_service.dart';
import '../../services/user_service.dart';
import '../../models/user_profile.dart';
import '../../models/meal_plan.dart';
import '../../widgets/meal_plan_widgets.dart';

class FoodScannerScreen extends StatefulWidget {
  const FoodScannerScreen({super.key});

  @override
  State<FoodScannerScreen> createState() => _FoodScannerScreenState();
}

class _FoodScannerScreenState extends State<FoodScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  final _descriptionController = TextEditingController();
  Map<String, dynamic>? _analysisResult;
  bool _loading = false;
  // Hold last AI meal plan text for button preview
  String? _aiMealPlanText;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _resultsKey = GlobalKey();

  // Food preparation details
  bool _isCookedFood = true;
  String _cookingMethod = 'Grilled';
  String _oilUsage = 'None';
  String _portionSize = 'Medium';
  int _currentStep = 0;

  final List<String> _cookingMethods = [
    'Grilled', 'Baked', 'Fried', 'Boiled', 'Steamed', 'Raw', 'Other'
  ];

  final List<String> _oilUsages = [
  'None', 'Light', 'Medium', 'Heavy'
  ];

  final List<String> _portionSizes = [
    'Small', 'Medium', 'Large', 'Extra Large'
  ];

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _analysisResult = null;
          _descriptionController.clear();
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  Future<void> _analyzeFood() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select an image first')));
      return;
    }

  try {
     setState(() { _loading = true; _analysisResult = null; });
       Uint8List bytes;
       if (kIsWeb) {
         // On web, File from path may not work; rely on XFile.readAsBytes via picker path
         bytes = await _selectedImage!.readAsBytes();
       } else {
         bytes = await _selectedImage!.readAsBytes();
       }

  final userService = Provider.of<UserService>(context, listen: false);
       // Ensure profile & readings loaded
       if (userService.userProfile == null) {
         await userService.loadUserProfile();
       }
       if (userService.sugarReadings.isEmpty) {
         await userService.loadSugarReadings();
       }
       final profileMap = userService.userProfile ?? {};
       final age = (profileMap['age'] ?? 0) is int ? (profileMap['age'] ?? 0) : int.tryParse(profileMap['age']?.toString() ?? '0') ?? 0;
       final gender = (profileMap['gender'] ?? 'Unknown').toString();
       final weight = (profileMap['weight'] is num) ? (profileMap['weight'] as num).toDouble() : double.tryParse(profileMap['weight']?.toString() ?? '0') ?? 0.0;
       final lastReadings = userService.sugarReadings.take(3).map((r) => (r['reading'] as num).toDouble()).toList();
       final userProfile = UserProfile(age: age, gender: gender, weight: weight, lastSugarReadings: lastReadings);

       // Normalize oil usage to a brief estimate
       String oilEstimate;
       if (_oilUsage.startsWith('Light')) oilEstimate = 'light';
       else if (_oilUsage.startsWith('Medium')) oilEstimate = 'medium';
       else if (_oilUsage.startsWith('Heavy')) oilEstimate = 'heavy';
       else oilEstimate = 'none';

  final ai = AIService();
  final (analysis, plan) = await ai.fullFlow(
         imageBytes: bytes,
         isCooked: _isCookedFood,
         cookingMethod: _cookingMethod,
         oilEstimate: oilEstimate,
         portionHint: _portionSize,
         profile: userProfile,
       );

       // Derive glucose impact score (simple mapping of risk)
       double impactScore;
       switch (analysis.glucoseRisk.toLowerCase()) {
         case 'low': impactScore = 2.5; break;
         case 'moderate':
         case 'medium': impactScore = 5.5; break;
         case 'high': impactScore = 8.5; break;
         default: impactScore = 5.0;
       }

       final recs = <String>[];
       if (analysis.glucoseRisk.toLowerCase() == 'high') {
         recs.add('High glucose risk: reduce portion or pair with high-fiber vegetables.');
       } else if (analysis.glucoseRisk.toLowerCase() == 'moderate') {
         recs.add('Moderate risk: monitor post-meal glucose and consider smaller portion.');
       } else {
         recs.add('Low risk: suitable choice, maintain balanced meal.');
       }
       if (analysis.nutrition != null && analysis.nutrition!.sugar > 15) {
         recs.add('Sugar content is relatively high; balance with protein or healthy fat.');
       }
       if (plan != null) {
         recs.add('Meal plan generated by AI. Tap "View Meal Plan" below.');
       }

  setState(() {
         _analysisResult = {
           'foodName': analysis.foodName,
           'portionGrams': analysis.estimatedPortionGrams,
           'confidence': analysis.confidence,
           'calories': analysis.nutrition?.calories ?? 0.0,
           'carbs': analysis.nutrition?.carbs ?? 0.0,
           'sugar': analysis.nutrition?.sugar ?? 0.0,
           'protein': analysis.nutrition?.protein ?? 0.0,
           'fat': analysis.nutrition?.fat ?? 0.0,
           'fiber': analysis.nutrition?.fiber ?? 0.0,
           'glucoseImpact': impactScore,
           'recommendations': recs,
         };
         _aiMealPlanText = plan != null ? _formatMealPlan(plan) : null;
       });
       // Scroll to results after frame is rendered
       WidgetsBinding.instance.addPostFrameCallback((_) {
         final ctx = _resultsKey.currentContext;
         if (ctx != null) {
           Scrollable.ensureVisible(
             ctx,
             duration: const Duration(milliseconds: 500),
             curve: Curves.easeInOut,
           );
         }
       });

       // Persist to reports for Health Reports > Food Analysis
       await userService.addCalorieReport(
         foodName: analysis.foodName,
         calories: analysis.nutrition?.calories ?? 0.0,
         glucoseImpact: impactScore,
         imageUrl: null,
         description: 'Portion: ${analysis.estimatedPortionGrams}g • Risk: ${analysis.glucoseRisk} • Confidence: ${(analysis.confidence * 100).toStringAsFixed(1)}%\nCal: ${(analysis.nutrition?.calories ?? 0).toStringAsFixed(0)} • C: ${(analysis.nutrition?.carbs ?? 0).toStringAsFixed(1)}g • S: ${(analysis.nutrition?.sugar ?? 0).toStringAsFixed(1)}g • F: ${(analysis.nutrition?.fat ?? 0).toStringAsFixed(1)}g • P: ${(analysis.nutrition?.protein ?? 0).toStringAsFixed(1)}g • Fi: ${(analysis.nutrition?.fiber ?? 0).toStringAsFixed(1)}g',
       );

       // Save AI meal plan text for Reports > Meal Plans tab
  if (_aiMealPlanText != null) {
         await userService.saveAiMealPlanText(_aiMealPlanText!);
       }
    } catch (e) {
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Analysis failed: $e')));
    } finally {
       if (mounted) setState(() { _loading = false; });
    }
  }

  void _saveAnalysis() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analysis saved (mock).')),
    );
  }

  MaterialColor _getGlucoseImpactColor(double impact) {
    if (impact <= 3) return Colors.green;
    if (impact <= 6) return Colors.orange;
    return Colors.red;
  }

  String _getGlucoseImpactText(double impact) {
    if (impact <= 3) return '(Low)';
    if (impact <= 6) return '(Medium)';
    return '(High)';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Scanner'),
        actions: [
          if (_analysisResult != null)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveAnalysis,
            ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Stepper(
              physics: const ClampingScrollPhysics(),
              currentStep: _currentStep,
              onStepContinue: () {
                if (_currentStep < 3) {
                  setState(() => _currentStep++);
                } else {
                  _analyzeFood();
                }
              },
              onStepCancel: () {
                if (_currentStep > 0) setState(() => _currentStep--);
              },
              controlsBuilder: (context, details) {
                return Row(
                  children: [
                    ElevatedButton(
                      onPressed: details.onStepContinue,
            child: Text(_currentStep == 3 ? 'Analyze' : 'Next'),
                    ),
                    if (_currentStep > 0) ...[
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: details.onStepCancel,
                        child: const Text('Back'),
                      ),
                    ]
                  ],
                );
              },
              steps: [
                Step(
                  title: const Text('Select Image'),
                  content: Column(
                    children: [
                      if (_selectedImage != null)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width - 64,
                          ),
                          child: kIsWeb
                              ? Image.network(_selectedImage!.path, fit: BoxFit.cover)
                              : Image.file(_selectedImage!, fit: BoxFit.cover),
                        ),
                      const SizedBox(height: 20),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Camera'),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Gallery'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  isActive: _currentStep >= 0,
                ),
                Step(
                  title: const Text('Cooking Method'),
                  content: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Is this cooked food?'),
                        value: _isCookedFood,
                        onChanged: (bool value) {
                          setState(() {
                            _isCookedFood = value;
                            if (!value) {
                              _cookingMethod = 'Raw';
                              _oilUsage = 'None';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_isCookedFood) ...[
                        DropdownButtonFormField<String>(
                          value: _cookingMethod,
                          decoration: const InputDecoration(
                            labelText: 'Cooking Method',
                            border: OutlineInputBorder(),
                          ),
                          items: _cookingMethods.map((String method) {
                            return DropdownMenuItem<String>(
                              value: method,
                              child: Text(method),
                            );
                          }).toList(),
                          onChanged: (String? value) {
                            setState(() => _cookingMethod = value ?? 'Grilled');
                          },
                        ),
                      ],
                    ],
                  ),
          isActive: _currentStep >= 1,
                ),
                Step(
                  title: const Text('Oil Usage'),
                  content: _isCookedFood
                      ? DropdownButtonFormField<String>(
                          value: _oilUsage,
                          decoration: const InputDecoration(
                            labelText: 'Oil Usage',
                            border: OutlineInputBorder(),
                          ),
                          items: _oilUsages.map((String usage) {
                            return DropdownMenuItem<String>(
                              value: usage,
                              child: Text(usage),
                            );
                          }).toList(),
                          onChanged: (String? value) {
                            setState(() => _oilUsage = value ?? 'None');
                          },
                        )
                      : const Text('No oil usage for raw food'),
          isActive: _currentStep >= 2,
                ),
                Step(
                  title: const Text('Portion & Notes'),
                  content: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _portionSize,
                        decoration: const InputDecoration(
                          labelText: 'Portion Size',
                          border: OutlineInputBorder(),
                        ),
                        items: _portionSizes.map((String size) {
                          return DropdownMenuItem<String>(
                            value: size,
                            child: Text(size),
                          );
                        }).toList(),
                        onChanged: (String? value) {
                          setState(() => _portionSize = value ?? 'Medium');
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Additional Notes (Optional)',
                          hintText: 'Any special ingredients or preparation methods...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
          isActive: _currentStep >= 3,
                ),
              ],
            ),
            if (_analysisResult != null) ...[
              const SizedBox(height: 24),
              Container(
                key: _resultsKey,
                child: _buildAnalysisCard(),
              ),
            ]
          ],
        ),
      ),
      if (_loading)
        Container(
          color: Colors.black45,
          child: const Center(child: CircularProgressIndicator()),
        ),
        ],
      ),
    );
  }

  Widget _buildAnalysisCard() {
    final name = _analysisResult!['foodName']?.toString() ?? 'Unknown Food';
    final portion = (_analysisResult!['portionGrams'] as num?)?.toInt() ?? 0;
    final confidence = (_analysisResult!['confidence'] as num?)?.toDouble() ?? 0.0;
    final calories = (_analysisResult!['calories'] as num).toDouble();
    final carbs = (_analysisResult!['carbs'] as num).toDouble();
    final sugar = (_analysisResult!['sugar'] as num).toDouble();
  final protein = (_analysisResult!['protein'] as num?)?.toDouble() ?? 0.0;
  final fat = (_analysisResult!['fat'] as num?)?.toDouble() ?? 0.0;
  final fiber = (_analysisResult!['fiber'] as num?)?.toDouble() ?? 0.0;
    final impact = (_analysisResult!['glucoseImpact'] as num).toDouble();
    final recs = (_analysisResult!['recommendations'] as List?)?.map((e) => e.toString()).toList() ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Results', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('$name – portion ${portion}g, confidence ${confidence.toStringAsFixed(2)}'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.local_fire_department, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Nutrition (per portion)', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          'Calories: ${calories.toStringAsFixed(1)}',
                          style: TextStyle(fontSize: 16, color: Colors.blue[700], fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Carbs: ${carbs.toStringAsFixed(1)} g',
                          style: TextStyle(fontSize: 15, color: Colors.blue[700]),
                        ),
                        Text(
                          'Sugar: ${sugar.toStringAsFixed(1)} g',
                          style: TextStyle(fontSize: 15, color: Colors.blue[700]),
                        ),
                        Text(
                          'Protein: ${protein.toStringAsFixed(1)} g',
                          style: TextStyle(fontSize: 15, color: Colors.blue[700]),
                        ),
                        Text(
                          'Fat: ${fat.toStringAsFixed(1)} g',
                          style: TextStyle(fontSize: 15, color: Colors.blue[700]),
                        ),
                        Text(
                          'Fiber: ${fiber.toStringAsFixed(1)} g',
                          style: TextStyle(fontSize: 15, color: Colors.blue[700]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getGlucoseImpactColor(impact)[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Icon(Icons.trending_up, color: _getGlucoseImpactColor(impact)[700]),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Glucose Impact', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('${impact.toStringAsFixed(1)}/10 ${_getGlucoseImpactText(impact)}',
                      style: TextStyle(fontSize: 16, color: _getGlucoseImpactColor(impact)[700], fontWeight: FontWeight.bold))
                ])
              ]),
            ),
            const SizedBox(height: 20),
            const Text('Recommendations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (recs.isEmpty)
              const Text('No recommendations.')
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: recs
                    .map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('• '),
                            Expanded(child: Text(r, style: TextStyle(color: Colors.grey[700]))),
                          ]),
                        ))
                    .toList(),
              ),
            const SizedBox(height: 20),
            if (_aiMealPlanText != null) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _showMealPlanDialog(_aiMealPlanText!),
                  icon: const Icon(Icons.restaurant_menu),
                  label: const Text('View Meal Plan'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saveAnalysis,
                child: const Text('Save Analysis', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  void _showMealPlanDialog(String planText) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AI Meal Plan ✨'),
        content: SingleChildScrollView(
          child: MealPlanView(planText: planText),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  String _formatMealPlan(MealAndLifestylePlan plan) {
    final b = StringBuffer();
    b.writeln('AI Meal Plan');
    b.writeln('');
    for (final m in plan.mealPlan) {
      b.writeln('- ${m.mealType}: ${m.name} • ${m.portionGrams}g • Cal ${m.calories.toStringAsFixed(0)} • C ${m.carbs.toStringAsFixed(1)} • S ${m.sugar.toStringAsFixed(1)}');
    }
    b.writeln('');
    if (plan.notes.isNotEmpty) {
      b.writeln('');
      b.writeln('Notes: ${plan.notes}');
    }
    return b.toString();
  }
}