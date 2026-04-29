import 'package:flutter/material.dart';

class SemaLanguage {
  const SemaLanguage({
    required this.code,
    required this.name,
    required this.endonym,
    required this.greeting,
  });
  final String code;
  final String name;
  final String endonym;
  final String greeting;
}

const semaLanguages = <SemaLanguage>[
  SemaLanguage(code: 'en', name: 'English',  endonym: 'English',    greeting: 'Hello'),
  SemaLanguage(code: 'fr', name: 'French',   endonym: 'Français',   greeting: 'Bonjour'),
  SemaLanguage(code: 'sw', name: 'Swahili',  endonym: 'Kiswahili',  greeting: 'Jambo'),
  SemaLanguage(code: 'tw', name: 'Twi',      endonym: 'Twi',        greeting: 'Akwaaba'),
  SemaLanguage(code: 'ga', name: 'Ga',       endonym: 'Gã',         greeting: 'Ojekoo'),
  SemaLanguage(code: 'yo', name: 'Yoruba',   endonym: 'Yorùbá',     greeting: 'Ẹ n lẹ'),
];

class QuickAction {
  const QuickAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

const quickActions = <QuickAction>[
  QuickAction('Symptoms',  Icons.spa_outlined),
  QuickAction('First aid', Icons.health_and_safety_outlined),
  QuickAction('Pregnancy', Icons.favorite_outline),
  QuickAction('Children',  Icons.child_care_outlined),
];

class FirstAidEntry {
  const FirstAidEntry(this.title, this.subtitle, this.duration);
  final String title;
  final String subtitle;
  final String duration;
}

const firstAidEntries = <FirstAidEntry>[
  FirstAidEntry('Heavy bleeding',  'Stop, elevate, compress', '2 min'),
  FirstAidEntry('Burn treatment',  'Cool water, no ice',      '3 min'),
  FirstAidEntry('Snake bite',      'Stay still, reach care',  '4 min'),
  FirstAidEntry('Choking · adult', 'Heimlich technique',      '2 min'),
  FirstAidEntry('Choking · child', 'Back blows, then thrusts','3 min'),
  FirstAidEntry('Heat stroke',     'Cool, hydrate, monitor',  '2 min'),
];
