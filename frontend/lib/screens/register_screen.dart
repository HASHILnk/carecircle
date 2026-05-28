import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Caregiver controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Patient controllers
  final _patientNameController = TextEditingController();
  final _patientAgeController = TextEditingController();
  final _patientGenderController = TextEditingController();
  final _medicalConditionController = TextEditingController();

  void _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    final success = await authService.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text.trim(),
      patientName: _patientNameController.text.trim(),
      patientAge: int.tryParse(_patientAgeController.text) ?? 60,
      patientGender: _patientGenderController.text.trim(),
      medicalCondition: _medicalConditionController.text.trim(),
    );

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration successful! Please login.')),
        );
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration failed. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Hero(
                    tag: 'logo',
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 60,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Caregiver Details', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                CustomTextField(label: 'Full Name', controller: _nameController),
                CustomTextField(label: 'Email', controller: _emailController, keyboardType: TextInputType.emailAddress),
                CustomTextField(label: 'Phone Number', controller: _phoneController, keyboardType: TextInputType.phone),
                CustomTextField(label: 'Password', controller: _passwordController, isPassword: true),
                CustomTextField(label: 'Confirm Password', controller: _confirmPasswordController, isPassword: true),
                
                const SizedBox(height: 32),
                Text('Patient Details', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                CustomTextField(label: 'Patient Name', controller: _patientNameController),
                Row(
                  children: [
                    Expanded(child: CustomTextField(label: 'Age', controller: _patientAgeController, keyboardType: TextInputType.number)),
                    const SizedBox(width: 16),
                    Expanded(child: CustomTextField(label: 'Gender', controller: _patientGenderController)),
                  ],
                ),
                CustomTextField(label: 'Medical Condition', controller: _medicalConditionController),
                
                const SizedBox(height: 48),
                Consumer<AuthService>(
                  builder: (context, auth, _) => CustomButton(
                    text: 'Register',
                    isLoading: auth.isLoading,
                    onPressed: _register,
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
