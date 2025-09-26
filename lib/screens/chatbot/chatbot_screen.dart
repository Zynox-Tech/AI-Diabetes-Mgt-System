import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/user_service.dart';
import '../../services/ai_service.dart';
import '../../models/user_profile.dart';
import '../../models/food_analysis.dart';
import '../../models/meal_plan.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _collectingPlan = false;
  int _planStep = 0;
  late final List<Map<String, dynamic>> _planQuestions = [
    {
      'key': 'diet',
      'text': 'Do you have any dietary preference?',
      'options': ['Balanced', 'Low-carb', 'High-protein', 'Vegetarian', 'Vegan', 'No preference'],
    },
    {
      'key': 'allergy',
      'text': 'Any allergies or foods to avoid?',
      'options': ['None', 'Nuts', 'Dairy', 'Gluten', 'Eggs', 'Seafood'],
    },
    {
      'key': 'cuisine',
      'text': 'Preferred cuisine today?',
      'options': ['Indian', 'Pakistani', 'Mediterranean', 'American', 'Chinese', 'No preference'],
    },
    {
      'key': 'carbPref',
      'text': 'Carb target per main meal?',
      'options': ['~30g', '~45g', '~60g', 'As recommended'],
    },
    {
      'key': 'activity',
      'text': 'Your activity level today?',
      'options': ['Low', 'Moderate', 'High'],
    },
    {
      'key': 'meals',
      'text': 'How many meals/snacks would you like?',
      'options': ['3 meals', '3 meals + 2 snacks'],
    },
    {
      'key': 'goal',
      'text': 'Primary goal for today\'s plan?',
      'options': ['Glucose stability', 'Weight control', 'Energy boost', 'Heart healthy'],
    },
  ];
  final _answers = <String, String>{};

  // Additional guided flows
  bool _collectingBreakfast = false;
  int _breakfastStep = 0;
  late final List<Map<String, dynamic>> _breakfastQuestions = [
    {
      'key': 'carb',
      'text': 'Breakfast carb target?',
      'options': ['~15-20g', '~30g', '~45g', 'Flexible'],
    },
    {
      'key': 'flavor',
      'text': 'Craving a flavor profile?',
      'options': ['Savory', 'Sweet', 'No preference'],
    },
    {
      'key': 'protein',
      'text': 'Preferred protein base?',
      'options': ['Eggs', 'Greek yogurt/Dairy', 'Plant-based', 'Any'],
    },
    {
      'key': 'time',
      'text': 'Time available this morning?',
      'options': ['Grab & go (5 min)', 'Quick (10 min)', 'Cooked (20 min)'],
    },
    {
      'key': 'fiber',
      'text': 'Fiber preference?',
      'options': ['Max fiber', 'Regular', 'Gluten-free'],
    },
  ];
  final _breakfastAnswers = <String, String>{};

  bool _collectingGlucose = false;
  int _glucoseStep = 0;
  late final List<Map<String, dynamic>> _glucoseQuestions = [
    {
      'key': 'range',
      'text': 'Your glucose reading range?',
      'options': ['<70', '70-110', '110-140', '140-180', '>180'],
    },
    {
      'key': 'context',
      'text': 'When was this reading taken?',
      'options': ['Fasting', 'Before meal', '2 hours after meal', 'Bedtime', 'Random'],
    },
    {
      'key': 'symptoms',
      'text': 'Any symptoms right now?',
      'options': ['None', 'Shaky/Sweaty', 'Dizzy/Confused', 'Thirsty/Frequent urination', 'Blurred vision/Nausea'],
    },
    {
      'key': 'recentExercise',
      'text': 'Exercised in the last 2 hours?',
      'options': ['Yes', 'No'],
    },
  ];
  final _glucoseAnswers = <String, String>{};

  bool _collectingExercise = false;
  int _exerciseStep = 0;
  late final List<Map<String, dynamic>> _exerciseQuestions = [
    {
      'key': 'level',
      'text': 'Your current activity level?',
      'options': ['Sedentary', 'Light', 'Moderate', 'Active'],
    },
    {
      'key': 'time',
      'text': 'Time available most days?',
      'options': ['10-15 min', '20-30 min', '30-45 min', '60+ min'],
    },
    {
      'key': 'preference',
      'text': 'Preferred activity type?',
      'options': ['Walking', 'Home workout (no equipment)', 'Gym', 'Yoga/Pilates', 'Cycling'],
    },
    {
      'key': 'limitations',
      'text': 'Any limitations to consider?',
      'options': ['None', 'Joint pain', 'Back pain', 'Heart condition', 'Neuropathy/Foot issues'],
    },
    {
      'key': 'goal',
      'text': 'Primary goal?',
      'options': ['Glucose control', 'Weight loss', 'Stamina', 'Strength'],
    },
  ];
  final _exerciseAnswers = <String, String>{};

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  void _initializeChat() {
    _messages = [
      ChatMessage(
        text: "Hello! I'm your AI diabetes assistant. I focus on safe, diabetes-friendly advice. I can help you with:\n\n"
            "🍽️ Personalized meal planning\n"
            "📊 Understanding glucose readings\n"
            "🏃 Lifestyle recommendations\n\n"
            "Choose a quick option below or type your question:",
        isUser: false,
        timestamp: DateTime.now(),
      ),
    ];
    // Add quick suggestion chips via a special message
    _messages.add(ChatMessage.quickOptions([
      'Create my meal plan',
      'What to eat for breakfast?',
      'Explain my glucose reading',
      'Exercise tips for diabetes',
    ]));
  _collectingPlan = false;
  _collectingBreakfast = false;
  _collectingGlucose = false;
  _collectingExercise = false;
  _answers.clear();
  _breakfastAnswers.clear();
  _glucoseAnswers.clear();
  _exerciseAnswers.clear();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

  // If we are in any guided flow, treat this as an answer
  final trimmed = text.trim();
  if (_collectingPlan) { _handlePlanAnswer(trimmed); return; }
  if (_collectingBreakfast) { _handleBreakfastAnswer(trimmed); return; }
  if (_collectingGlucose) { _handleGlucoseAnswer(trimmed); return; }
  if (_collectingExercise) { _handleExerciseAnswer(trimmed); return; }

    // Handle quick option triggers
    if (text.toLowerCase().contains('create my meal plan') || text.toLowerCase().contains('meal plan')) {
      _startMealPlanFlow();
      return;
    }

  // Additional quick option triggers
  final lower = text.toLowerCase();
  if (lower.contains('breakfast')) { _startBreakfastFlow(); return; }
  if (lower.contains('explain my glucose') || lower.contains('glucose reading')) { _startGlucoseFlow(); return; }
  if (lower.contains('exercise tips') || lower.contains('exercise for diabetes')) { _startExerciseFlow(); return; }

    // Simulate intent-based response for general chat
    Future.delayed(const Duration(milliseconds: 400), () {
      _generateResponse(text);
    });
  }

  void _generateResponse(String userMessage) {
    String response = _getAIResponse(userMessage.toLowerCase());

    setState(() {
      _messages.add(ChatMessage(
        text: response,
        isUser: false,
        timestamp: DateTime.now(),
      ));
      _isTyping = false;
    });

    _scrollToBottom();
  }

  String _getAIResponse(String message) {
    final userService = Provider.of<UserService>(context, listen: false);
    final profile = userService.userProfile;

    // Greetings
    if (message.contains('hello') || message.contains('hi') || message.contains('hey')) {
      return "Hello! How are you feeling today? Would you like to share your current glucose reading or ask about your meal plan?";
    }

    // Glucose/Sugar related questions
    if (message.contains('glucose') || message.contains('sugar') || message.contains('blood sugar')) {
      if (message.contains('high') || message.contains('elevated')) {
        return "High blood glucose can be concerning. Here are some immediate steps:\n\n"
            "💧 Drink plenty of water\n"
            "🚶‍♂️ Take a light walk if possible\n"
            "🍎 Avoid sugary foods and drinks\n"
            "📞 Contact your doctor if levels remain high\n\n"
            "What was your recent reading? I can help you understand if it's within your target range.";
      } else if (message.contains('low')) {
        return "Low blood glucose requires immediate attention:\n\n"
            "🍯 Consume 15-20g of fast-acting carbs (glucose tablets, honey, or fruit juice)\n"
            "⏰ Wait 15 minutes and recheck\n"
            "🍪 If still low, repeat the treatment\n"
            "📞 Seek medical help if symptoms persist\n\n"
            "Are you experiencing symptoms like shakiness, sweating, or confusion?";
      } else {
        return "I'd be happy to help with glucose management! Here are some general tips:\n\n"
            "📊 Normal range: 70-140 mg/dL\n"
            "🕐 Check before and 2 hours after meals\n"
            "📝 Keep a log of readings and patterns\n"
            "🍽️ Pair carbs with protein and fiber\n\n"
            "Would you like to add a glucose reading now, or do you have specific questions about your levels?";
      }
    }

    // Food and meal related questions
    if (message.contains('food') || message.contains('meal') || message.contains('eat') || message.contains('diet')) {
      return "Great question about nutrition! Here are diabetic-friendly eating tips:\n\n"
          "🥗 Fill half your plate with non-starchy vegetables\n"
          "🍖 Include lean protein (chicken, fish, tofu)\n"
          "🍚 Choose complex carbs (brown rice, quinoa)\n"
          "🥑 Add healthy fats (avocado, nuts, olive oil)\n"
          "⏰ Eat regular meals to maintain stable glucose\n\n"
          "Would you like me to generate a personalized meal plan for you? I'll need some information about your preferences and current health status.";
    }

  // Meal plan requests
  if (message.contains('meal plan') || message.contains('planning') || message.contains('create my meal plan')) {
      if (profile == null || !(profile['isProfileComplete'] ?? false)) {
        return "I'd love to create a personalized meal plan for you! However, I need some information first:\n\n"
            "👤 Age and gender\n"
            "⚖️ Current weight\n"
            "🩺 Health history\n"
            "📊 Recent glucose readings\n\n"
            "Please complete your profile first, then I can generate a meal plan tailored specifically for you!";
      } else {
    WidgetsBinding.instance.addPostFrameCallback((_) => _startMealPlanFlow());
    return "Great! I'll generate a diabetes-friendly meal plan. First, here's what I have:\n\n"
            "Age: ${profile['age'] ?? 'Not set'}\n"
            "Weight: ${profile['weight'] ?? 'Not set'} kg\n"
            "Gender: ${profile['gender'] ?? 'Not set'}\n\n"
      "I'll ask 4 quick questions to personalize it further.";
      }
    }

    // Exercise related
    if (message.contains('exercise') || message.contains('workout') || message.contains('activity')) {
      return "Exercise is fantastic for diabetes management! Here are some guidelines:\n\n"
          "🚶‍♂️ Start with 30 minutes of walking daily\n"
          "💪 Include strength training 2-3 times per week\n"
          "📊 Check glucose before and after exercise\n"
          "💧 Stay hydrated during workouts\n"
          "⚠️ Carry glucose tablets for low blood sugar\n\n"
          "What type of activities do you enjoy? I can suggest a routine that fits your lifestyle!";
    }

    // Medication related
    if (message.contains('medication') || message.contains('insulin') || message.contains('medicine')) {
      return "I can provide general information about diabetes medications, but please remember:\n\n"
          "⚠️ Always consult your healthcare provider for medication advice\n"
          "💊 Take medications as prescribed\n"
          "📝 Keep a log of medication times and effects\n"
          "📞 Report any side effects to your doctor\n\n"
          "I'm not qualified to give specific medical advice. Do you have questions about managing your daily routine around medications?";
    }

    // Symptoms
    if (message.contains('symptom') || message.contains('feeling') || message.contains('sick')) {
      return "I'm concerned about your symptoms. Common diabetes symptoms include:\n\n"
          "🚰 Increased thirst and urination\n"
          "😴 Fatigue and weakness\n"
          "👁️ Blurred vision\n"
          "🍽️ Increased hunger\n"
          "⚠️ Slow-healing wounds\n\n"
          "If you're experiencing severe symptoms, please contact your healthcare provider immediately. Would you like some general tips for managing daily symptoms?";
    }

    // Emergency situations
    if (message.contains('emergency') || message.contains('urgent') || message.contains('help')) {
      return "🚨 If this is a medical emergency, please call emergency services immediately!\n\n"
          "For diabetes emergencies:\n"
          "📞 Call 911 for severe symptoms\n"
          "🏥 Go to ER for persistent high/low glucose\n"
          "👨‍⚕️ Contact your doctor for concerning changes\n\n"
          "I'm here to provide general information and support, but cannot replace professional medical care. Are you currently safe and stable?";
    }

    // Default responses based on keywords
    if (message.contains('thanks') || message.contains('thank you')) {
      return "You're very welcome! I'm here whenever you need diabetes support. Remember to check your glucose regularly and follow your healthcare team's guidance. Is there anything else I can help you with today?";
    }

    // Profile/information collection
    if (message.contains('profile') || message.contains('information') || message.contains('details')) {
      return "I can help you set up your health profile! I'll need:\n\n"
          "📅 Your age\n"
          "⚖️ Current weight\n"
          "👤 Gender\n"
          "🩺 Any relevant health conditions\n"
          "📊 Recent glucose readings\n\n"
          "This information helps me provide personalized advice. You can update your profile in the Profile section of the app.";
    }

    // Default response
    return "I understand you're asking about diabetes management. Here are some ways I can help:\n\n"
        "🍽️ Meal planning and nutrition advice\n"
        "📊 Glucose reading interpretation\n"
        "🏃‍♂️ Exercise recommendations\n"
        "💡 General diabetes tips\n"
        "📝 Health information collection\n\n"
        "Could you be more specific about what you'd like to know? For example, you could ask:\n"
        "• 'What should I eat for breakfast?'\n"
        "• 'My glucose is 180, what should I do?'\n"
        "• 'Can you create a meal plan for me?'";
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Diabetes Assistant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _initializeChat();
                _collectingPlan = false;
                _answers.clear();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isTyping) {
                  return _buildTypingIndicator();
                }
                final msg = _messages[index];
                if (msg.isQuickOptions) {
                  return _buildQuickOptions(msg.options!);
                }
                return _buildMessageBubble(msg);
              },
            ),
          ),
          
          // Input Field
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Ask me about diabetes management...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: _sendMessage,
                    maxLines: null,
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: () => _sendMessage(_messageController.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startMealPlanFlow() async {
    final userService = Provider.of<UserService>(context, listen: false);
    if (userService.userProfile == null || !(userService.userProfile!['isProfileComplete'] ?? false)) {
      setState(() {
        _messages.add(ChatMessage(
          text: 'Please complete your profile first (age, gender, weight, recent readings) to create a personalized plan.',
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
      _scrollToBottom();
      return;
    }

    setState(() {
      _collectingPlan = true;
      _planStep = 0;
      _answers.clear();
      _messages.add(ChatMessage(
        text: 'Let\'s create your diabetes-friendly meal plan. I\'ll ask a few quick questions.',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
    await Future.delayed(const Duration(milliseconds: 200));
    _askNextQuestion();
  }

  // Breakfast flow
  void _startBreakfastFlow() async {
    setState(() {
      _collectingPlan = false;
      _collectingBreakfast = true;
      _collectingGlucose = false;
      _collectingExercise = false;
      _breakfastStep = 0;
      _breakfastAnswers.clear();
      _messages.add(ChatMessage(
        text: 'Let\'s pick a diabetes-friendly breakfast. Answer a few quick choices.',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
    await Future.delayed(const Duration(milliseconds: 200));
    _askNextBreakfastQuestion();
  }

  void _askNextBreakfastQuestion() {
    if (_breakfastStep >= _breakfastQuestions.length) {
      _finishAndSuggestBreakfast();
      return;
    }
    final q = _breakfastQuestions[_breakfastStep];
    setState(() {
      _messages.add(ChatMessage(text: q['text'] as String, isUser: false, timestamp: DateTime.now()));
      _messages.add(ChatMessage.quickOptions(List<String>.from(q['options'] as List)));
    });
    _scrollToBottom();
  }

  void _handleBreakfastAnswer(String answer) {
    final q = _breakfastQuestions[_breakfastStep];
    _breakfastAnswers[q['key'] as String] = answer;
    _breakfastStep += 1;
    _askNextBreakfastQuestion();
  }

  void _finishAndSuggestBreakfast() {
    setState(() { _isTyping = true; });
    _scrollToBottom();
    Future.delayed(const Duration(milliseconds: 300), () {
      final carb = _breakfastAnswers['carb'] ?? 'Flexible';
      final flavor = _breakfastAnswers['flavor'] ?? 'No preference';
      final protein = _breakfastAnswers['protein'] ?? 'Any';
      final time = _breakfastAnswers['time'] ?? 'Quick (10 min)';
      final fiber = _breakfastAnswers['fiber'] ?? 'Regular';

      String pickPortion(String base, String carbs) {
        // Lightly adjust portion/carb line by target
        if (carb.contains('15')) return '$base • ~20g net carbs';
        if (carb.contains('30')) return '$base • ~30g net carbs';
        if (carb.contains('45')) return '$base • ~45g net carbs';
        return '$base • $carbs';
      }

      final savory = <String>[
        pickPortion('Veggie omelette (2 eggs) + 1 slice whole‑grain toast', '~25–30g'),
        pickPortion('Besan chilla (2 small) with spinach + plain yogurt', '~25–35g'),
        pickPortion('Avocado + cottage cheese on whole‑grain toast', '~25–30g'),
      ];

      final sweet = <String>[
        pickPortion('Greek yogurt parfait (unsweetened) + berries + chia', '~20–30g'),
        pickPortion('Overnight oats (1/3–1/2 cup dry) + nuts + cinnamon', '~30–40g'),
        pickPortion('High‑fiber toast + peanut butter + apple slices', '~25–35g'),
      ];

      // Protein preference nudges selection
      List<String> pool;
      if (flavor == 'Savory') {
        pool = savory;
        if (protein.contains('Plant')) {
          pool[0] = pickPortion('Tofu bhurji (scramble) + 1 small roti (atta)', '~25–30g');
        } else if (protein.contains('Greek') || protein.contains('Dairy')) {
          pool[2] = pickPortion('Cottage cheese bowl + tomato + cucumber + olive oil', '~15–20g');
        }
      } else if (flavor == 'Sweet') {
        pool = sweet;
        if (protein.contains('Eggs')) {
          pool[0] = pickPortion('2 boiled eggs + small fruit + 6–8 almonds', '~15–20g');
        } else if (fiber == 'Max fiber') {
          pool[1] = pickPortion('Overnight chia‑oat mix (more chia, less oats)', '~20–25g');
        }
      } else {
        pool = [...savory.take(2), sweet.first];
      }

      // Time constraint nudges quicker options
      if (time.startsWith('Grab')) {
        pool = [
          pickPortion('Greek yogurt (unsweetened) cup + handful berries + nuts', '~20–25g'),
          pickPortion('2 boiled eggs + 1 small fruit', '~15–20g'),
          pickPortion('Peanut butter on high‑fiber toast', '~20–25g'),
        ];
      } else if (time.startsWith('Quick')) {
        // keep as is
      } else {
        // Cooked (20 min): allow slightly more elaborate
        pool.add(pickPortion('Vegetable upma (rava) small bowl + yogurt', '~35–45g'));
      }

      final tips = <String>[
        if (fiber == 'Max fiber') 'Aim for higher‑fiber carbs (oats, bran, multigrain roti).',
        'Pair carbs with protein and healthy fats to slow glucose spikes.',
        'Check glucose 2 hours after new breakfasts to see your personal response.',
      ];

      final reply = StringBuffer()
        ..writeln("Here are diabetes‑friendly breakfast ideas based on your picks:")
        ..writeln("")
        ..writeln("• ${pool[0]}")
        ..writeln("• ${pool[1]}")
        ..writeln("• ${pool[2]}")
        ..writeln("")
        ..writeln("Tips:");
      for (final t in tips) reply.writeln('• $t');

      setState(() {
        _messages.add(ChatMessage(text: reply.toString(), isUser: false, timestamp: DateTime.now()));
        _isTyping = false;
        _collectingBreakfast = false;
      });
      _scrollToBottom();
    });
  }

  // Glucose explanation flow
  void _startGlucoseFlow() async {
    setState(() {
      _collectingPlan = false;
      _collectingBreakfast = false;
      _collectingGlucose = true;
      _collectingExercise = false;
      _glucoseStep = 0;
      _glucoseAnswers.clear();
      _messages.add(ChatMessage(
        text: 'Let\'s interpret your glucose reading. Choose the options that fit.',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
    await Future.delayed(const Duration(milliseconds: 200));
    _askNextGlucoseQuestion();
  }

  void _askNextGlucoseQuestion() {
    if (_glucoseStep >= _glucoseQuestions.length) {
      _finishAndExplainGlucose();
      return;
    }
    final q = _glucoseQuestions[_glucoseStep];
    setState(() {
      _messages.add(ChatMessage(text: q['text'] as String, isUser: false, timestamp: DateTime.now()));
      _messages.add(ChatMessage.quickOptions(List<String>.from(q['options'] as List)));
    });
    _scrollToBottom();
  }

  void _handleGlucoseAnswer(String answer) {
    final q = _glucoseQuestions[_glucoseStep];
    _glucoseAnswers[q['key'] as String] = answer;
    _glucoseStep += 1;
    _askNextGlucoseQuestion();
  }

  void _finishAndExplainGlucose() {
    setState(() { _isTyping = true; });
    _scrollToBottom();
    Future.delayed(const Duration(milliseconds: 300), () {
      final range = _glucoseAnswers['range'] ?? '110-140';
      final context = _glucoseAnswers['context'] ?? 'Random';
      final symptoms = _glucoseAnswers['symptoms'] ?? 'None';
      final exercised = _glucoseAnswers['recentExercise'] ?? 'No';

      String status;
      if (range.startsWith('<')) status = 'Low';
      else if (range.startsWith('70')) status = 'Within target for many pre‑meal situations';
      else if (range.startsWith('110') || range.startsWith('140-')) status = 'Mildly elevated';
      else status = 'High';

      final nowTips = <String>[];
      if (range.startsWith('<70') || symptoms.contains('Shaky') || symptoms.contains('Dizzy')) {
        nowTips.add('Treat low: take 15–20g fast carbs (glucose tabs/juice/honey), recheck in 15 minutes.');
      } else if (range.contains('>180')) {
        nowTips.addAll([
          'Hydrate with water and consider a light 10–15 min walk if safe.',
          'Avoid high‑carb/high‑sugar foods for the next meal/snack.',
        ]);
      } else {
        nowTips.add('Stay steady: pair carbs with protein/fiber and monitor 2h after meals.');
      }
      if (exercised == 'Yes' && (context.contains('after') || context == 'Random')) {
        nowTips.add('Recent exercise can transiently lower or raise glucose; trend over the next few hours.');
      }

      final targetNote = () {
        if (context == 'Fasting' || context == 'Before meal') {
          return 'Typical pre‑meal targets are often in the 80–130 mg/dL range for many adults (individual targets vary).';
        } else if (context.contains('2 hours')) {
          return 'Many guidelines aim for <180 mg/dL about 2 hours after meals (personal targets vary).';
        } else {
          return 'Targets depend on timing; trends matter more than a single value.';
        }
      }();

      final seekHelp = <String>[
        'Seek urgent care if severe symptoms, very low (<54) or very high readings persist, or ketones are suspected.',
      ];

      final sb = StringBuffer()
        ..writeln('Here\'s an interpretation of your selection:')
        ..writeln('• Status: $status')
        ..writeln('• Context: $context')
        ..writeln('• Symptoms: $symptoms')
        ..writeln('')
        ..writeln('What to do now:');
      for (final t in nowTips) sb.writeln('• $t');
      sb
        ..writeln('')
        ..writeln('Targets & notes:')
        ..writeln('• $targetNote')
        ..writeln('')
        ..writeln('When to seek help:');
      for (final s in seekHelp) sb.writeln('• $s');

      setState(() {
        _messages.add(ChatMessage(text: sb.toString(), isUser: false, timestamp: DateTime.now()));
        _isTyping = false;
        _collectingGlucose = false;
      });
      _scrollToBottom();
    });
  }

  // Exercise tips flow
  void _startExerciseFlow() async {
    setState(() {
      _collectingPlan = false;
      _collectingBreakfast = false;
      _collectingGlucose = false;
      _collectingExercise = true;
      _exerciseStep = 0;
      _exerciseAnswers.clear();
      _messages.add(ChatMessage(
        text: 'Let\'s tailor safe exercise tips for diabetes. Answer a few questions.',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
    await Future.delayed(const Duration(milliseconds: 200));
    _askNextExerciseQuestion();
  }

  void _askNextExerciseQuestion() {
    if (_exerciseStep >= _exerciseQuestions.length) {
      _finishAndSuggestExercise();
      return;
    }
    final q = _exerciseQuestions[_exerciseStep];
    setState(() {
      _messages.add(ChatMessage(text: q['text'] as String, isUser: false, timestamp: DateTime.now()));
      _messages.add(ChatMessage.quickOptions(List<String>.from(q['options'] as List)));
    });
    _scrollToBottom();
  }

  void _handleExerciseAnswer(String answer) {
    final q = _exerciseQuestions[_exerciseStep];
    _exerciseAnswers[q['key'] as String] = answer;
    _exerciseStep += 1;
    _askNextExerciseQuestion();
  }

  void _finishAndSuggestExercise() {
    setState(() { _isTyping = true; });
    _scrollToBottom();
    Future.delayed(const Duration(milliseconds: 300), () {
      final level = _exerciseAnswers['level'] ?? 'Light';
      final time = _exerciseAnswers['time'] ?? '20-30 min';
      final pref = _exerciseAnswers['preference'] ?? 'Walking';
      final lim = _exerciseAnswers['limitations'] ?? 'None';
      final goal = _exerciseAnswers['goal'] ?? 'Glucose control';

      String intensity() {
        if (level == 'Sedentary') return 'Start gentle (RPE 3–4/10).';
        if (level == 'Light') return 'Moderate pace (RPE 4–5/10).';
        if (level == 'Moderate') return 'Brisk/moderate (RPE 5–6/10).';
        return 'Moderate‑vigorous as tolerated (RPE 6/10).';
      }

      String primaryCardio() {
        final base = (pref == 'Cycling') ? 'Cycling' : 'Walking';
        if (pref == 'Yoga/Pilates') return 'Yoga flow with brisk walking on alternate days';
        if (pref == 'Home workout (no equipment)') return 'Low‑impact cardio circuit at home';
        if (pref == 'Gym') return 'Treadmill/elliptical or cycling';
        return base;
      }

      String timeBlock() {
        switch (time) {
          case '10-15 min': return '10–15 min most days';
          case '20-30 min': return '20–30 min most days';
          case '30-45 min': return '30–45 min most days';
          default: return '45–60 min most days';
        }
      }

      final mod = <String>[];
      if (lim == 'Joint pain') mod.add('Prefer low‑impact options (flat walking, cycling, swimming, chair exercises).');
      if (lim == 'Back pain') mod.add('Focus on neutral‑spine movements; add gentle core (bird‑dog, dead bug). Avoid heavy bending/twisting.');
      if (lim == 'Heart condition') mod.add('Start very gradual and consult your clinician about safe intensity.');
      if (lim.contains('Neuropathy')) mod.add('Check feet before/after activity; choose well‑cushioned footwear and smooth surfaces.');

      final strength = (pref == 'Yoga/Pilates')
          ? '2–3×/week short core + balance sessions (e.g., planks, bridges, side‑leg raises).'
          : '2–3×/week simple strength: squats to chair, wall push‑ups, rows with bands or light weights.';

      final sb = StringBuffer()
        ..writeln('Personalized exercise tips:')
        ..writeln('')
        ..writeln('• Cardio: ${primaryCardio()} — ${timeBlock()}. ${intensity()}')
        ..writeln('• Strength: $strength')
        ..writeln('• Flexibility: 5–10 min after sessions (hamstrings, calves, hips, shoulders)')
        ..writeln('')
        ..writeln('Goal focus: $goal')
        ..writeln('')
        ..writeln('Safety checklist:')
        ..writeln('• Check glucose before and 2h after new routines; carry fast carbs for lows.')
        ..writeln('• Hydrate and wear supportive footwear; increase time gradually (10% rule).')
        ..writeln('• If glucose is very high or very low, stabilize first before exercising.');
      for (final m in mod) sb.writeln('• $m');

      setState(() {
        _messages.add(ChatMessage(text: sb.toString(), isUser: false, timestamp: DateTime.now()));
        _isTyping = false;
        _collectingExercise = false;
      });
      _scrollToBottom();
    });
  }

  void _askNextQuestion() {
    if (_planStep >= _planQuestions.length) {
      _finishAndGeneratePlan();
      return;
    }
    final q = _planQuestions[_planStep];
    setState(() {
      _messages.add(ChatMessage(text: q['text'] as String, isUser: false, timestamp: DateTime.now()));
      _messages.add(ChatMessage.quickOptions(List<String>.from(q['options'] as List)));
    });
    _scrollToBottom();
  }

  void _handlePlanAnswer(String answer) {
    final q = _planQuestions[_planStep];
    _answers[q['key'] as String] = answer;
    _planStep += 1;
    _askNextQuestion();
  }

  Future<void> _finishAndGeneratePlan() async {
    setState(() {
      _isTyping = true;
    });
    _scrollToBottom();

    final userService = Provider.of<UserService>(context, listen: false);
    // Ensure latest data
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
    final profile = UserProfile(age: age, gender: gender, weight: weight, lastSugarReadings: lastReadings);

    final prefsText = _answers.entries.map((e) => '${e.key}: ${e.value}').join('; ');

    final ai = AIService();
    final dummyAnalysis = FoodAnalysis(
      foodName: 'Personalized Plan',
      ingredients: const [],
      preparation: '',
      estimatedPortionGrams: 0,
      confidence: 1.0,
      possibleFoodNames: const [],
      glucoseRisk: 'Low',
      nutrition: NutritionFacts(
        calories: 0,
        carbs: 0,
        sugar: 0,
        protein: 0,
        fat: 0,
        portionGrams: 0,
        per100gCalories: 0,
      ),
    );

    try {
      final plan = await ai.generateMealPlan(profile: profile, analysis: dummyAnalysis, forceNew: true, preferences: prefsText);
      final planText = _formatMealPlan(plan);
      await userService.saveAiMealPlanText(planText);

      setState(() {
        _messages.add(ChatMessage(text: 'Here\'s your personalized diabetic-friendly meal plan:\n\n$planText', isUser: false, timestamp: DateTime.now()));
        _isTyping = false;
        _collectingPlan = false;
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(text: 'Sorry, I couldn\'t generate the meal plan right now: $e', isUser: false, timestamp: DateTime.now()));
        _isTyping = false;
        _collectingPlan = false;
      });
    }
    _scrollToBottom();
  }

  String _formatMealPlan(MealAndLifestylePlan plan) {
    final b = StringBuffer();
    for (final m in plan.mealPlan) {
      b.writeln('- ${m.mealType}: ${m.name} • ${m.portionGrams}g • Cal ${m.calories.toStringAsFixed(0)} • C ${m.carbs.toStringAsFixed(1)} • S ${m.sugar.toStringAsFixed(1)}');
    }
    b.writeln('');
    b.writeln('Lifestyle:');
    b.writeln('• Exercise: ${plan.lifestylePlan.exercise}');
    b.writeln('• Hydration: ${plan.lifestylePlan.hydration}');
    b.writeln('• Sleep: ${plan.lifestylePlan.sleep}');
    if (plan.notes.isNotEmpty) {
      b.writeln('');
      b.writeln('Notes: ${plan.notes}');
    }
    return b.toString();
  }

  // Quick options UI
  Widget _buildQuickOptions(List<String> options) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((o) {
        return ActionChip(
          label: Text(o),
          onPressed: () => _sendMessage(o),
        );
      }).toList(),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              radius: 16,
              child: const Icon(
                Icons.smart_toy,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 8),
          ],
          
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: message.isUser 
                    ? Theme.of(context).primaryColor 
                    : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser ? Colors.white : Colors.black87,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${message.timestamp.hour}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: message.isUser 
                          ? Colors.white70 
                          : Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          if (message.isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.grey[300],
              radius: 16,
              child: Icon(
                Icons.person,
                color: Colors.grey[600],
                size: 16,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).primaryColor,
            radius: 16,
            child: const Icon(
              Icons.smart_toy,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 40,
                  height: 20,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildDot(0),
                      _buildDot(1),
                      _buildDot(2),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 600 + (index * 200)),
      curve: Curves.easeInOut,
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: Colors.grey[600],
        shape: BoxShape.circle,
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isQuickOptions;
  final List<String>? options;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isQuickOptions = false,
    this.options,
  });

  ChatMessage.quickOptions(List<String> opts)
      : text = '',
        isUser = false,
        timestamp = DateTime.now(),
        isQuickOptions = true,
        options = opts;
}
