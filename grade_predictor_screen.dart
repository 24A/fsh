// lib/screens/grade_predictor_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/grade_model.dart';
import '../models/saved_calculation.dart';
import '../widgets/custom_drawer.dart';

class GradePredictorScreen extends StatefulWidget {
  const GradePredictorScreen({super.key});
  @override
  State<GradePredictorScreen> createState() => _GradePredictorScreenState();
}

class _GradePredictorScreenState extends State<GradePredictorScreen> {
  // All internal state and methods remain the same.
  dynamic _currentCalculationKey;
  final List<String> _categories = ['Assignments', 'Quizzes', 'Tests', 'Labs', 'Projects', 'Exams', 'Other'];
  Map<String, List<Assignment>> _categoryAssignments = {};
  final Map<String, bool> _isExpanded = {};
  final _targetGradeController = TextEditingController();
  GradeResult? _result;

  @override
  void initState() { super.initState(); _reset(); }
  @override
  void dispose() { _targetGradeController.dispose(); super.dispose(); }

  void _reset() {
    setState(() {
      _currentCalculationKey = null;
      _categoryAssignments = {};
      for (var cat in _categories) {
        _categoryAssignments[cat] = [];
        _isExpanded[cat] = false;
      }
      _result = null;
      _targetGradeController.clear();
    });
  }
  
  // All other methods like _predictGrade, _showSaveDialog, etc., are unchanged.
  void _addAssignment(Assignment newAssignment) { setState(() { _categoryAssignments[newAssignment.category]!.add(newAssignment); _predictGrade(); }); }
  void _predictGrade() { final all = _categoryAssignments.values.expand((e) => e).toList(); if (all.isEmpty) { setState(() => _result = null); return; } setState(() { _result = GradeCalculator.calculate(assignments: all, targetGrade: double.tryParse(_targetGradeController.text) ?? 0.0); }); }
  void _showSaveDialog() { final nameController = TextEditingController(); final formKey = GlobalKey<FormState>(); if (_currentCalculationKey != null) { final box = Hive.box<SavedCalculation>('calculations_${FirebaseAuth.instance.currentUser?.uid}'); nameController.text = box.get(_currentCalculationKey)?.name ?? ''; } showDialog(context: context, builder: (context) => AlertDialog(title: const Text('Save Calculation'), content: Form(key: formKey, child: TextFormField(controller: nameController, decoration: const InputDecoration(hintText: "e.g., Science Midterm"), validator: (value) => (value == null || value.isEmpty) ? 'Please enter a name' : null)), actions: [ TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), ElevatedButton(onPressed: () { if (formKey.currentState!.validate()) { _saveCalculation(nameController.text); Navigator.pop(context); } }, child: const Text('Save')) ])); }
  void _saveCalculation(String name) { final box = Hive.box<SavedCalculation>('calculations_${FirebaseAuth.instance.currentUser?.uid}'); final assignments = _categoryAssignments.values.expand((list) => list).toList(); final calculation = SavedCalculation(name: name, assignments: assignments, lastUpdated: DateTime.now()); if (_currentCalculationKey != null) { box.put(_currentCalculationKey, calculation); } else { box.add(calculation).then((key) => setState(() => _currentCalculationKey = key)); } ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved "$name" successfully!'), backgroundColor: Colors.green)); }
  void _showLoadDialog() { showDialog(context: context, builder: (context) { final box = Hive.box<SavedCalculation>('calculations_${FirebaseAuth.instance.currentUser?.uid}'); return AlertDialog(title: const Text('Load Calculation'), content: SizedBox(width: double.maxFinite, child: ValueListenableBuilder(valueListenable: box.listenable(), builder: (context, Box<SavedCalculation> box, _) { if (box.values.isEmpty) return const Center(child: Text('No saved calculations.')); return ListView.builder(shrinkWrap: true, itemCount: box.length, itemBuilder: (context, index) { final key = box.keyAt(index); final calc = box.get(key)!; return Card(child: ListTile(title: Text(calc.name), subtitle: Text('Updated: ${DateFormat('d/M/y H:m').format(calc.lastUpdated)}'), onTap: () { _loadCalculation(key); Navigator.pop(context); }, trailing: IconButton(icon: Icon(Icons.delete_outline, color: Colors.red.shade400), onPressed: () => _deleteCalculation(key)))); }); })), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))]); }); }
  void _loadCalculation(dynamic key) { final box = Hive.box<SavedCalculation>('calculations_${FirebaseAuth.instance.currentUser?.uid}'); final calculation = box.get(key); if (calculation != null) { setState(() { _reset(); _currentCalculationKey = key; for (final assignment in calculation.assignments) { _categoryAssignments[assignment.category]?.add(assignment); } _predictGrade(); }); } }
  void _deleteCalculation(dynamic key) { final box = Hive.box<SavedCalculation>('calculations_${FirebaseAuth.instance.currentUser?.uid}'); final name = box.get(key)?.name ?? 'Calculation'; box.delete(key); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted "$name".'), backgroundColor: Colors.orange)); }

  @override
  Widget build(BuildContext context) {
    final themeColor = Colors.red.shade700;
    return Scaffold(
      endDrawer: const CustomDrawer(),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            automaticallyImplyLeading: false,
            backgroundColor: themeColor,
            pinned: true,
            expandedHeight: 220,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.red.shade700, Colors.red.shade900], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Grade Predictor", style: GoogleFonts.montserrat(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      // ignore: deprecated_member_use
                      Text("Current Predicted Grade", style: GoogleFonts.inter(color: Colors.white.withOpacity(0.8))),
                      const SizedBox(height: 4),
                      Text(_result != null ? "${_result!.overallGrade.toStringAsFixed(2)}%" : "0.00%", style: GoogleFonts.montserrat(fontSize: 56, fontWeight: FontWeight.w800, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.folder_open_outlined), color: Colors.white, onPressed: _showLoadDialog, tooltip: "Load Calculation"),
              IconButton(icon: const Icon(Icons.save_outlined), color: Colors.white, onPressed: _showSaveDialog, tooltip: "Save Calculation"),
              IconButton(icon: const Icon(Icons.refresh), color: Colors.white, onPressed: _reset, tooltip: "New Calculation"),
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu_rounded, color: Colors.white),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                  tooltip: 'Open Menu',
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildCategories(),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _predictGrade,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Calculate Current Grade"),
                  ),
                  const SizedBox(height: 24),
                  if (_result != null) _buildResultsSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // All other build methods remain unchanged.
  Widget _buildCategories() {
    return Column(
      children: _categories.map((cat) {
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.symmetric(vertical: 8),
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.1),
          child: Column(
            children: [
              ListTile(
                title: Text(cat, style: GoogleFonts.montserrat(fontWeight: FontWeight.w600)),
                trailing: Icon(_isExpanded[cat]! ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
                onTap: () => setState(() => _isExpanded[cat] = !_isExpanded[cat]!),
              ),
              if (_isExpanded[cat]!)
                Column(
                  children: [
                    _AssignmentEntryForm(category: cat, onAddAssignment: _addAssignment),
                    _buildAssignmentList(cat),
                    const SizedBox(height: 8),
                  ],
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
  Widget _buildAssignmentList(String category) {
    final list = _categoryAssignments[category]!;
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        itemBuilder: (ctx, i) {
          final item = list[i];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            child: ListTile(
              title: Text(item.name),
              subtitle: Text("Score: ${item.score}/${item.total} • Weight: ${item.weight}%"),
              trailing: IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                onPressed: () {
                  setState(() {
                    list.removeAt(i);
                    _predictGrade();
                  });
                },
              ),
            ),
          );
        },
      ),
    );
  }
  Widget _buildResultsSection() {
    return Column(
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _resultStat("Overall", "${_result!.overallGrade.toStringAsFixed(1)}%", Colors.green.shade700),
                _resultStat("GPA", _result!.gpa.toStringAsFixed(2), Colors.blue.shade700),
                _resultStat("Used", "${_result!.weightCompleted.toStringAsFixed(0)}%", Colors.purple.shade700),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.only(top: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Detailed Analysis", style: GoogleFonts.montserrat(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _analysisRow("Current Average", "${_result!.overallGrade.toStringAsFixed(1)}%"),
                _analysisRow("Weighted Grade", "${_result!.weightedGrade.toStringAsFixed(1)}%"),
                _analysisRow("GPA Equivalent", _result!.gpa.toStringAsFixed(2)),
                _analysisRow("Weight Completed", "${_result!.weightCompleted.toStringAsFixed(0)}%"),
                _analysisRow("Weight Remaining", "${_result!.weightRemaining.toStringAsFixed(0)}%"),
                _analysisRow("Letter Grade", _result!.letterGrade),
              ],
            ),
          ),
        ),
      ],
    );
  }
  Widget _resultStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.inter(color: Colors.grey.shade700)),
      ],
    );
  }
  Widget _analysisRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: Colors.grey.shade700)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _AssignmentEntryForm extends StatefulWidget {
  final String category;
  final Function(Assignment) onAddAssignment;
  const _AssignmentEntryForm({required this.category, required this.onAddAssignment});
  @override
  State<_AssignmentEntryForm> createState() => _AssignmentEntryFormState();
}

class _AssignmentEntryFormState extends State<_AssignmentEntryForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _scoreController = TextEditingController();
  final _totalController = TextEditingController();
  final _weightController = TextEditingController();
  @override
  void dispose() {
    _nameController.dispose();
    _scoreController.dispose();
    _totalController.dispose();
    _weightController.dispose();
    super.dispose();
  }
  void _submitForm() {
    if (_formKey.currentState?.validate() ?? false) {
      final score = double.tryParse(_scoreController.text) ?? 0.0;
      final total = double.tryParse(_totalController.text) ?? 1.0;
      final weight = double.tryParse(_weightController.text) ?? 0.0;
      final newAssignment = Assignment(category: widget.category, name: _nameController.text, score: score, total: total, weight: weight);
      widget.onAddAssignment(newAssignment);
      _nameController.clear();
      _scoreController.clear();
      _totalController.clear();
      _weightController.clear();
      FocusScope.of(context).unfocus();
    }
  }
  @override
  Widget build(BuildContext context) {
    final themeColor = Colors.red.shade700;
    InputDecoration modernDecoration({required String label, IconData? icon}) {
      return InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: Colors.grey.shade600, size: 20) : null,
        filled: true,
        fillColor: Colors.black.withOpacity(0.04),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: themeColor, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.red.shade400, width: 2)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.red.shade400, width: 2)),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Add New Grade to ${widget.category}", style: GoogleFonts.montserrat(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey.shade800)),
            const SizedBox(height: 16),
            TextFormField(controller: _nameController, decoration: modernDecoration(label: "Name", icon: Icons.class_), validator: (v) => v!.isEmpty ? "Enter a name" : null),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextFormField(controller: _scoreController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: modernDecoration(label: "Earned"), validator: (v) => v!.isEmpty ? "Required" : null)),
                const SizedBox(width: 8),
                Expanded(child: TextFormField(controller: _totalController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: modernDecoration(label: "Total"), validator: (v) {
                  if (v!.isEmpty) return "Required";
                  if ((double.tryParse(v) ?? 0.0) == 0.0) return "Can't be 0";
                  return null;
                })),
                const SizedBox(width: 8),
                Expanded(child: TextFormField(controller: _weightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: modernDecoration(label: "Weight %"), validator: (v) => v!.isEmpty ? "Required" : null)),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitForm,
                icon: const Icon(Icons.add_task),
                label: const Text("Add Grade"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}