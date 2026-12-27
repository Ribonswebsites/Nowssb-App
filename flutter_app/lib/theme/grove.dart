/// Grove — the green studio. One switch, the whole home wears it.
library;

import 'package:flutter/material.dart';

import '../data/settings.dart';

bool get groveOn => Settings.instance.topPicksSkin;

const kGroveSage = Color(0xFF5F8D6A);
const kGroveDeep = Color(0xFF3E684C);
const kGroveCream = Color(0xFFEBE5B9);
const kGroveMist = Color(0xFFE4F0E4);
const kGroveInk = Color(0xFF173024);
