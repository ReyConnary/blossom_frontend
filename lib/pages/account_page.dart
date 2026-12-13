import 'package:blossom_app/widgets/personnel_avatar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/current_user.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'login_page.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  Future<void> _logout(BuildContext context) async {
    await AuthService.logout();
    Get.offAll(() => const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            PersonnelAvatar(picture: CurrentUser.picture, radius: 56),
            const SizedBox(height: 16),
            Text(
              CurrentUser.fullName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              CurrentUser.isAdmin ? 'Admin' : (CurrentUser.isPekerja ? 'Pekerja' : 'Manager/Master'),
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout, color: kDangerColor),
                label: const Text('Keluar', style: TextStyle(color: kDangerColor)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: kDangerColor)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}