// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:iconsax_plus/iconsax_plus.dart';
// import 'package:melcombe/src/view/signup/signup_notifier.dart';
// import 'package:oktoast/oktoast.dart';

// import '../../../constants/mel_colors.dart';
// import '../../../widgets/custombtn.dart';
// import '../../../widgets/customtextfield.dart';
// import '../../../widgets/detailstext1.dart';
// import '../login/login_screen.dart';

// class SignUpScreen extends ConsumerStatefulWidget {
//   const SignUpScreen({super.key});

//   @override
//   ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
// }

// class _SignUpScreenState extends ConsumerState<SignUpScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _fadeAnimation;
//   late Animation<Offset> _slideAnimation;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       duration: const Duration(milliseconds: 400),
//       vsync: this,
//     );
//     _fadeAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: Curves.easeInOut,
//     );
//     _slideAnimation = Tween<Offset>(
//       begin: const Offset(0, 1), // Starts from bottom
//       end: Offset.zero, // Ends at its original position
//     ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
//     _controller.forward(); // Start the animation
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final signupNotifier = ref.watch(signupNotifierProvider);

//     ref.listen(signupNotifierProvider, (previous, next) {
//       if (previous?.status.isLoading == true && next.status.isSuccess) {
//         showToast(
//           "Signup successful!, check your email for verification",
//           position: ToastPosition.bottom,
//           backgroundColor: Colors.green,
//           radius: 8.0,
//         );
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (context) => const LoginScreen()),
//         );
//       } else if (previous?.status.isError == false && next.status.isError) {
//         showToast(
//           "${next.errorMessage?.message}",
//           position: ToastPosition.bottom,
//           backgroundColor: Colors.red,
//           radius: 8.0,
//         );
//       }
//     });
//     return GestureDetector(
//       onTap: () {
//         FocusScope.of(context).unfocus();
//       },
//       child: Scaffold(
//         body: Stack(
//           children: [
//             // Background color with News Wave text and image
//             Container(
//               width: double.infinity,
//               color: MelColors.primaryColor,
//               child: FadeTransition(
//                 opacity: _fadeAnimation,
//                 child: Column(
//                   mainAxisAlignment: MainAxisAlignment.start,
//                   children: [
//                     SizedBox(height: 100), // Add some spacing from the top
//                     Image.asset(
//                       "images/melcombe.png",
//                       height: 250,
//                       width: 250,
//                       color: Colors.white,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//             // Main content
//             Positioned.fill(
//               child: Align(
//                 alignment: Alignment.bottomCenter,
//                 child: SlideTransition(
//                   position: _slideAnimation,
//                   child: Container(
//                     height: MediaQuery.of(context).size.height * 0.6,
//                     decoration: const BoxDecoration(
//                       color: Colors.white,
//                       borderRadius: BorderRadius.only(
//                         topLeft: Radius.circular(30),
//                         topRight: Radius.circular(30),
//                       ),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.symmetric(horizontal: 20.0),
//                       child: SingleChildScrollView(
//                         child: Column(
//                           children: [
//                             const SizedBox(height: 20),
//                             const Text1(
//                               text1: 'SignUp',
//                               size: 24,
//                               color: MelColors.primaryColor,
//                             ),
//                             const SizedBox(height: 20),
//                             CustomTextField(
//                               label: 'Username',
//                               icon: IconsaxPlusBold.profile,
//                               onChanged: (value) {
//                                 ref
//                                     .read(signupNotifierProvider.notifier)
//                                     .setEmail(value);
//                               },
//                             ),
//                             const SizedBox(height: 20),

//                             // const CustomTextField(
//                             //   label: 'Password',
//                             //   icon: IconsaxPlusBold.lock,
//                             //   icon2: IconsaxPlusBold.eye,
//                             // ),
//                             // const SizedBox(height: 20),

//                             // const CustomTextField(
//                             //   label: 'Confirm Password',
//                             //   icon: IconsaxPlusBold.lock,
//                             //   icon2: IconsaxPlusBold.eye,
//                             // ),
//                             // const SizedBox(height: 5),
//                             // Row(
//                             //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                             //   children: [
//                             //     Row(
//                             //       children: [
//                             //         Checkbox(
//                             //           value: _rememberMe,
//                             //           onChanged: (value) {
//                             //             setState(() {
//                             //               _rememberMe = value!;
//                             //             });
//                             //           },
//                             //           activeColor: MelColors.primaryColor,
//                             //         ),
//                             //         const Text('Remember me'),
//                             //       ],
//                             //     ),
//                             //   ],
//                             // ),
//                             const SizedBox(height: 30),
//                             CustomButton(
//                               text: 'Signup',
//                               isLoading: signupNotifier.status.isLoading,
//                               onTap: () {
//                                 ref
//                                     .read(signupNotifierProvider.notifier)
//                                     .signup();
//                                 // Navigator.push(
//                                 //   context,
//                                 //   MaterialPageRoute(
//                                 //     builder: (context) => Home(),
//                                 //   ),
//                                 // );
//                               },
//                             ),
//                             const SizedBox(height: 20),
//                             // const Text('or continue with'),
//                             // const SizedBox(height: 20),
//                             // const Row(
//                             //   children: [
//                             //     AuthTab(
//                             //       image: 'images/icons8-facebook-48.png',
//                             //       text: 'Facebook',
//                             //     ),
//                             //     SizedBox(width: 12),
//                             //     AuthTab(
//                             //       image: 'images/icons8-google-48.png',
//                             //       text: 'Google',
//                             //     ),
//                             //   ],
//                             // ),
//                             // const SizedBox(height: 20),
//                             Row(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 const Text("Don't have an account? "),
//                                 GestureDetector(
//                                   onTap: () {
//                                     Navigator.pushReplacement(
//                                       context,
//                                       MaterialPageRoute(
//                                         builder:
//                                             (context) => const LoginScreen(),
//                                       ),
//                                     );
//                                   },
//                                   child: const Text(
//                                     'Login',
//                                     style: TextStyle(
//                                       color:
//                                           MelColors
//                                               .primaryColor, // Replace with your specific color
//                                       fontWeight: FontWeight.bold,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             const SizedBox(height: 20),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
