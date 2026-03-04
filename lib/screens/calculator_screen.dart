import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';
import '../../utils/colors.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expression = '';
  String _result = '0';
  String _history = '';
  bool _isScientific = false;

  // الأزرار الأساسية
  final List<String> _basicButtons = [
    'C', '⌫', '%', '÷',
    '7', '8', '9', '×',
    '4', '5', '6', '-',
    '1', '2', '3', '+',
    '±', '0', '.', '=',
  ];

  // الأزرار العلمية - مصفوفة ثنائية الأبعاد لتنظيم أفضل
  final List<List<String>> _scientificButtons = [
    ['C', '⌫', '%', '÷', '(', ')'],
    ['7', '8', '9', '×', 'sin', 'cos'],
    ['4', '5', '6', '-', 'tan', 'log'],
    ['1', '2', '3', '+', '√', 'x²'],
    ['±', '0', '.', '=', 'xʸ', 'π'],
  ];

  void _onButtonPressed(String button) {
    setState(() {
      if (button == 'C') {
        _expression = '';
        _result = '0';
        _history = '';
      } else if (button == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
          _calculateResult();
        }
      } else if (button == '=') {
        _calculateResult();
        _history = _expression;
        _expression = _result;
      } else if (button == '±') {
        if (_expression.isNotEmpty) {
          if (_expression.startsWith('-')) {
            _expression = _expression.substring(1);
          } else {
            _expression = '-$_expression';
          }
          _calculateResult();
        }
      } else if (button == 'sin' || button == 'cos' || button == 'tan') {
        _expression += '$button(';
      } else if (button == '√') {
        _expression += 'sqrt(';
      } else if (button == 'x²') {
        _expression += '^2';
        _calculateResult();
      } else if (button == 'xʸ') {
        _expression += '^';
      } else if (button == 'π') {
        _expression += 'pi';
        _calculateResult();
      } else if (button == 'log') {
        _expression += 'log(';
      } else if (button == 'ln') {
        _expression += 'ln(';
      } else if (button == '(' || button == ')') {
        _expression += button;
      } else {
        // استبدال الرموز
        String value = button;
        if (button == '×') value = '*';
        if (button == '÷') value = '/';

        _expression += value;
        _calculateResult();
      }
    });
  }

  void _calculateResult() {
    try {
      String exp = _expression
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('π', 'pi');

      Parser parser = Parser();
      Expression expression = parser.parse(exp);
      ContextModel contextModel = ContextModel();
      double eval = expression.evaluate(EvaluationType.REAL, contextModel);

      // تنسيق النتيجة
      if (eval == eval.toInt()) {
        _result = eval.toInt().toString();
      } else {
        _result = eval.toStringAsFixed(8)
            .replaceAll(RegExp(r'0*$'), '')
            .replaceAll(RegExp(r'\.$'), '');
        if (_result.length > 10) {
          _result = eval.toStringAsExponential(6);
        }
      }
    } catch (e) {
      // تجاهل الأخطاء عند المعادلات غير المكتملة
    }
  }

  Color _getButtonColor(String button) {
    if (button == '=') return AppColors.primary;
    if (button == 'C') return Colors.red.shade400;
    if (button == '⌫') return Colors.orange.shade400;
    if (['÷', '×', '-', '+', '%'].contains(button)) {
      return AppColors.calculatorColor.withOpacity(0.9);
    }
    if (['sin', 'cos', 'tan', 'log', '√', 'x²', 'xʸ', 'π', '(', ')'].contains(button)) {
      return AppColors.secondary.withOpacity(0.9);
    }
    return Colors.grey.shade100;
  }

  Color _getTextColor(String button) {
    if (button == '=' || button == 'C' || button == '⌫' ||
        ['÷', '×', '-', '+', '%'].contains(button) ||
        ['sin', 'cos', 'tan', 'log', '√', 'x²', 'xʸ', 'π', '(', ')'].contains(button)) {
      return Colors.white;
    }
    return AppColors.textPrimary;
  }

  Widget _buildButton(String text) {
    final isLargeButton = text == '=' || text == '0';

    return Material(
      color: _getButtonColor(text),
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _onButtonPressed(text),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontSize: text.length > 2 ? 16 : 20,
              fontWeight: FontWeight.w600,
              color: _getTextColor(text),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isLandscape = screenSize.width > screenSize.height;
    final isSmallScreen = screenSize.height < 700;
    final isTablet = screenSize.shortestSide > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.calculatorColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    'الحاسبة ${_isScientific ? 'العلمية' : 'الأساسية'}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isScientific ? Icons.calculate_outlined : Icons.science_outlined,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        _isScientific = !_isScientific;
                      });
                    },
                  ),
                ],
              ),
            ),

            // مساحة العرض
            Flexible(
              flex: 2,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // التاريخ
                    if (_history.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          _history,
                          style: TextStyle(
                            fontSize: isSmallScreen ? 14 : 16,
                            color: AppColors.textSecondary.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                    // المعادلة الحالية
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _expression.isEmpty ? '0' : _expression,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 22 : 26,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary.withOpacity(0.8),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),
                    Divider(height: 1, color: Colors.grey.shade300),
                    const SizedBox(height: 12),

                    // النتيجة
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _result,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 30 : 36,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // الأزرار - باستخدام Expanded مع SingleChildScrollView
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _isScientific
                    ? _buildScientificButtons(isLandscape, isTablet)
                    : _buildBasicButtons(isLandscape),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // دالة لبناء الأزرار الأساسية
  Widget _buildBasicButtons(bool isLandscape) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isLandscape ? 6 : 4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: isLandscape ? 1.5 : 1.0,
      ),
      itemCount: _basicButtons.length,
      itemBuilder: (context, index) {
        final button = _basicButtons[index];
        return _buildButton(button);
      },
    );
  }

  // دالة لبناء الأزرار العلمية مع إمكانية التمرير
  Widget _buildScientificButtons(bool isLandscape, bool isTablet) {
    final crossAxisCount = isLandscape ? 8 : (isTablet ? 6 : 4);

    return SingleChildScrollView(
      child: Column(
        children: [
          ..._scientificButtons.map((row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: row.map((button) {
                  return Expanded(
                    child: Container(
                      height: 60,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      child: Material(
                        color: _getButtonColor(button),
                        elevation: 2,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => _onButtonPressed(button),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            alignment: Alignment.center,
                            child: Text(
                              button,
                              style: TextStyle(
                                fontSize: button.length > 2 ? 16 : 20,
                                fontWeight: FontWeight.w600,
                                color: _getTextColor(button),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}