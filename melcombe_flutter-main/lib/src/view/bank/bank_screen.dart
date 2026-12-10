import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/bank/bank_notifier.dart';
import 'package:melcombe/src/view/widgets/custombtn.dart';
import 'package:melcombe/src/view/widgets/customtextfield.dart';
import 'package:oktoast/oktoast.dart';

class BankDetailsScreen extends ConsumerStatefulWidget {
  const BankDetailsScreen({super.key});

  @override
  ConsumerState<BankDetailsScreen> createState() => _BankDetailsScreenState();
}

class _BankDetailsScreenState extends ConsumerState<BankDetailsScreen> {
  final TextEditingController _accountNameController = TextEditingController();
  final TextEditingController _accountNumberController =
      TextEditingController();
  final TextEditingController _sortCodeController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = ref.read(bankStateNotifierProvider);

    _accountNameController.text = state.accountName;
    _accountNumberController.text = state.accountNumber;
    _sortCodeController.text = state.sortCode;
    _bankNameController.text = state.bankName;
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _accountNumberController.dispose();
    _sortCodeController.dispose();
    _bankNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(bankStateNotifierProvider.notifier);
    final state = ref.watch(bankStateNotifierProvider);

    ref.listen(bankStateNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        showToast(
          'Bank details updated successfully',
          position: ToastPosition.bottom,
          backgroundColor: MelColors.primaryColor,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
        Navigator.pop(context);
      } else if (previous?.status.isError == false && next.status.isError) {
        showToast(
          "${next.errorMessage?.message}",
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    });
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Bank Details',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colorScheme.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: colorScheme.primary,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: Icon(
              IconsaxPlusLinear.arrow_left,
              color: colorScheme.onPrimary,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              // Header Section
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: MelColors.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: MelColors.primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      IconsaxPlusBold.bank,
                      color: MelColors.primaryColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Update Bank Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: MelColors.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Please enter your bank account details for payments',
                            style: TextStyle(
                              fontSize: 14,
                              color: MelColors.text2Color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Form Fields
              const Text(
                'Account Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: MelColors.text1Color,
                ),
              ),
              const SizedBox(height: 16),

              // Account Name
              CustomTextField(
                label: 'Account Holder Name *',
                icon: IconsaxPlusBold.user,
                controller: _accountNameController,
                onChanged: (value) {
                  notifier.setAccountName(value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Account name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Account Number
              CustomTextField(
                label: 'Account Number *',
                icon: IconsaxPlusBold.card,
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  notifier.setAccountNumber(value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Account number is required';
                  }
                  if (value.length < 8) {
                    return 'Please enter a valid account number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Sort Code
              CustomTextField(
                label: 'Sort Code *',
                icon: IconsaxPlusBold.code,
                controller: _sortCodeController,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  notifier.setSortCode(value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Sort code is required';
                  }
                  if (value.length < 6) {
                    return 'Please enter a valid sort code';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Bank Name
              CustomTextField(
                label: 'Bank Name *',
                icon: IconsaxPlusBold.building,
                controller: _bankNameController,
                onChanged: (value) {
                  notifier.setBankName(value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Bank name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Submit Button
              CustomButton(
                text: 'Update Bank Details',
                onTap: () {
                  // Hide keyboard
                  FocusScope.of(context).unfocus();

                  // Validate and submit
                  if (notifier.validateBankDetails()) {
                    notifier.uploadBankDetails();
                  }
                },
                isLoading: state.status.isLoading,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
