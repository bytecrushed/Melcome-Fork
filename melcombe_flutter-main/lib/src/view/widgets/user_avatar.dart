import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/utils/encrypted_file_util.dart';

final staffAvatarProvider = FutureProvider.family
    .autoDispose<String?, ({int staffId, String token})>((ref, args) async {
      return EncryptedFileUtil.getFilePath(
        fileName: 'profile_pic',
        staffId: args.staffId,
        token: args.token,
      );
    });

class AppUserAvatar extends ConsumerWidget {
  const AppUserAvatar({
    super.key,
    required this.userId,
    this.userName,
    this.size = 48,
  });

  final int userId;
  final String? userName;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // final accessToken =
    //     ref.watch(authControllerProvider).loginModel?.accessToken ?? '';

    // final avatarAsyncValue = ref.watch(
    //   staffAvatarProvider((staffId: userId, token: accessToken)),
    // );

    return Container(
      height: 48,
      width: 48,
      decoration: BoxDecoration(
        color: Color(0xffE3FCFE),
        shape: BoxShape.circle,
      ),
      child: _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    if (userName?.isNotEmpty == true) {
      return Center(
        child: Text(
          userName![0].toUpperCase(),
          style: const TextStyle(
            color: MelColors.primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      );
    } else {
      return Icon(
        IconsaxPlusBold.profile,
        color: MelColors.primaryColor,
        size: 24,
      );
    }
  }
}
