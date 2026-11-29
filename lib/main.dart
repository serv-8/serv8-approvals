// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Serv8:Approvals entry point.
library;

import 'package:flutter/material.dart';

import 'app.dart';

export 'app.dart' show ApprovalsApp;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ApprovalsApp());
}
