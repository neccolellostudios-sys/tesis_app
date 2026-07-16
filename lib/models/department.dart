import 'package:flutter/material.dart';

import '../services/user_session.dart';

@immutable
class Department {
  const Department(
      {required this.id,
      required this.name,
      required this.icon,
      required this.role});

  final String id;
  final String name;
  final IconData icon;
  final UserRole role;

  static const List<Department> departments = <Department>[
    Department(
        id: 'vale',
        name: 'Vale',
        icon: Icons.local_parking_rounded,
        role: UserRole.personel),
    Department(
        id: 'danisma',
        name: 'Danışma Görevlisi',
        icon: Icons.support_agent_rounded,
        role: UserRole.danisma),
  ];
}
