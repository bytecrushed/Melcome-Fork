import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/message/message_notifier.dart';
import 'package:melcombe/src/view/widgets/custombtn.dart';
import 'package:melcombe/src/view/widgets/customtextfield.dart';
import 'package:oktoast/oktoast.dart';

class SendMessageScreen extends ConsumerStatefulWidget {
  const SendMessageScreen({super.key});

  @override
  ConsumerState<SendMessageScreen> createState() => _SendMessageScreenState();
}

class _SendMessageScreenState extends ConsumerState<SendMessageScreen> {
  final TextEditingController _receiverIdController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final notifier = ref.read(messageStateNotifierProvider.notifier);
    final messageState = ref.read(messageStateNotifierProvider);

    // Fetch staff list when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifier.fetchAllStaff();
    });

    _receiverIdController.text = messageState.selectedStaff?.name ?? '';
    _subjectController.text = messageState.subject;
    _bodyController.text = messageState.body;
  }

  @override
  void dispose() {
    _receiverIdController.dispose();
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _showStaffSelectionBottomSheet(BuildContext context) {
    final notifier = ref.read(messageStateNotifierProvider.notifier);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final state = ref.watch(messageStateNotifierProvider);
            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.5,
              maxChildSize: 0.9,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            IconsaxPlusBold.profile_2user,
                            color: MelColors.primaryColor,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Select Staff',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: MelColors.text1Color,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Search field
                      TextField(
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          hintText: 'Search staff...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                        ),
                        onChanged: (value) {
                          // Implement search functionality if needed
                        },
                      ),
                      const SizedBox(height: 16),
                      // Staff list
                      if (state.staffLoadingStatus == AsyncStatus.loading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (state.staffErrorMessage != null)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 48,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  state.staffErrorMessage?.message ??
                                      'Error loading staff',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.red),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    notifier.fetchAllStaff();
                                    Navigator.pop(context);
                                    Future.delayed(
                                      const Duration(milliseconds: 300),
                                      () => _showStaffSelectionBottomSheet(
                                        context,
                                      ),
                                    );
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (state.staffList.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: Text(
                              'No staff found',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: state.staffList.length,
                            itemBuilder: (context, index) {
                              final staff = state.staffList[index];
                              final isSelected =
                                  state.selectedStaff?.id == staff.id;
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: MelColors.primaryColor
                                      .withValues(alpha: 0.1),
                                  backgroundImage:
                                      staff.profilePic != null &&
                                              staff.profilePic!.isNotEmpty
                                          ? NetworkImage(staff.profilePic!)
                                          : null,
                                  child:
                                      staff.profilePic == null ||
                                              staff.profilePic!.isEmpty
                                          ? Text(
                                            (staff.name?.isNotEmpty == true)
                                                ? staff.name![0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                              color: MelColors.primaryColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          )
                                          : null,
                                ),
                                title: Text(staff.name ?? 'Unknown'),
                                subtitle: Text(
                                  'Staff ID: ${staff.staffId ?? 'N/A'}',
                                ),
                                trailing:
                                    isSelected
                                        ? const Icon(
                                          Icons.check_circle,
                                          color: MelColors.primaryColor,
                                        )
                                        : null,
                                selected: isSelected,
                                onTap: () {
                                  notifier.selectStaff(staff);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(messageStateNotifierProvider.notifier);
    final state = ref.watch(messageStateNotifierProvider);

    ref.listen(messageStateNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        showToast(
          'Message sent successfully',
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Send Message',
          style: theme.textTheme.titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(IconsaxPlusLinear.arrow_left),
          onPressed: () {
            Navigator.pop(context);
          },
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
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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
                    IconsaxPlusBold.message,
                    color: MelColors.primaryColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Send Message',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: MelColors.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Send a message to another user in the system',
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
              'Message Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: MelColors.text1Color,
              ),
            ),
            const SizedBox(height: 16),

            // Receiver ID
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Receiver *',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: MelColors.text1Color,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {
                    _showStaffSelectionBottomSheet(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade500),
                    ),
                    child: Row(
                      children: [
                        const Icon(IconsaxPlusBold.profile, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            state.selectedStaff?.name ?? 'Select staff',
                            style: TextStyle(
                              color:
                                  state.selectedStaff != null
                                      ? MelColors.text1Color
                                      : Colors.grey.shade500,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const Icon(
                          IconsaxPlusBold.arrow_down_1,
                          color: MelColors.primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
                if (state.staffLoadingStatus == AsyncStatus.loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              MelColors.primaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Loading staff list...',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                if (state.staffErrorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      state.staffErrorMessage?.message ?? 'Error loading staff',
                      style: const TextStyle(fontSize: 12, color: Colors.red),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Subject
            CustomTextField(
              label: 'Subject *',
              icon: IconsaxPlusBold.document_text,
              controller: _subjectController,
              onChanged: (value) {
                notifier.setSubject(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Subject is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Message Body
            CustomTextField(
              label: 'Message *',
              icon: IconsaxPlusBold.message_text,
              controller: _bodyController,
              onChanged: (value) {
                notifier.setBody(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Message body is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),

            // Submit Button
            CustomButton(
              text: 'Send Message',
              onTap: () {
                // Hide keyboard
                FocusScope.of(context).unfocus();

                // Validate and submit
                if (notifier.validateMessageDetails()) {
                  notifier.sendMessage();
                }
              },
              isLoading: state.status.isLoading,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
