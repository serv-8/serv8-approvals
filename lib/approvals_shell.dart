// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The approvals shell.
///
/// A single queue: the decision is the whole job, so there is nowhere else to
/// go. The signed-in identity and the sign-out are always visible, because an
/// approver needs to be certain which account is recording the decision - the
/// ledger attributes it to that account.
library;

import 'package:flutter/material.dart';

import 'app_context.dart';
import 'screens/queue_page.dart';
import 'theme.dart';

class ApprovalsShell extends StatefulWidget {
  const ApprovalsShell({super.key});

  @override
  State<ApprovalsShell> createState() => _ApprovalsShellState();
}

class _ApprovalsShellState extends State<ApprovalsShell> {
  @override
  Widget build(BuildContext context) {
    final ctx = ApprovalsScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: serv8Accent,
                borderRadius: BorderRadius.circular(7),
              ),
              alignment: Alignment.center,
              child: const Text('S8',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11)),
            ),
            const SizedBox(width: Sentin8Spacing.sm),
            const Text('Serv8:Approvals'),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Sentin8Spacing.sm),
            child: Center(
              child: Text(ctx.user?.email ?? '',
                  style: Sentin8Text.labelSmall
                      .copyWith(color: Sentin8Colors.textSecondary)),
            ),
          ),
          TextButton.icon(
            onPressed: ctx.signOut,
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: Container(
        color: Sentin8Colors.background,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: const SingleChildScrollView(
              padding: EdgeInsets.all(Sentin8Spacing.xl),
              child: QueuePage(),
            ),
          ),
        ),
      ),
    );
  }
}
