import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AxisIconOption {
  final String key;
  final String label;
  final IconData icon;

  const AxisIconOption(this.key, this.label, this.icon);
}

class AxisIcons {
  AxisIcons._();

  static const List<AxisIconOption> categoryIcons = [
    AxisIconOption('home', 'Moradia', LucideIcons.home),
    AxisIconOption('utensils', 'Alimentação', LucideIcons.utensils),
    AxisIconOption('shopping_cart', 'Mercado', LucideIcons.shoppingCart),
    AxisIconOption('coffee', 'Café', LucideIcons.coffee),
    AxisIconOption('car', 'Carro', LucideIcons.car),
    AxisIconOption('truck', 'Transporte', LucideIcons.truck),
    AxisIconOption('heart_pulse', 'Saúde', LucideIcons.heartPulse),
    AxisIconOption('pill', 'Farmácia', LucideIcons.pill),
    AxisIconOption('stethoscope', 'Consultas', LucideIcons.stethoscope),
    AxisIconOption('dumbbell', 'Academia', LucideIcons.dumbbell),
    AxisIconOption('gamepad2', 'Jogos', LucideIcons.gamepad2),
    AxisIconOption('film', 'Streaming', LucideIcons.film),
    AxisIconOption('plane', 'Viagem', LucideIcons.plane),
    AxisIconOption('graduation_cap', 'Educação', LucideIcons.graduationCap),
    AxisIconOption('book_open', 'Livros', LucideIcons.bookOpen),
    AxisIconOption('shirt', 'Vestuário', LucideIcons.shirt),
    AxisIconOption('smartphone', 'Eletrônicos', LucideIcons.smartphone),
    AxisIconOption('gift', 'Presentes', LucideIcons.gift),
    AxisIconOption('zap', 'Energia', LucideIcons.zap),
    AxisIconOption('droplet', 'Água', LucideIcons.droplet),
    AxisIconOption('wifi', 'Internet', LucideIcons.wifi),
    AxisIconOption('credit_card', 'Cartão', LucideIcons.creditCard),
    AxisIconOption('landmark', 'Banco', LucideIcons.landmark),
    AxisIconOption('banknote', 'Salário', LucideIcons.banknote),
    AxisIconOption('briefcase', 'Trabalho', LucideIcons.briefcase),
    AxisIconOption('wallet', 'Carteira', LucideIcons.wallet),
    AxisIconOption('piggy_bank', 'Caixinha', LucideIcons.piggyBank),
    AxisIconOption('trending_up', 'Investimento', LucideIcons.trendingUp),
    AxisIconOption('shield_alert', 'Dívida', LucideIcons.shieldAlert),
    AxisIconOption('receipt', 'Contas', LucideIcons.receipt),
    AxisIconOption('file_text', 'Contrato', LucideIcons.fileText),
    AxisIconOption('percent', 'Juros/Taxas', LucideIcons.percent),
    AxisIconOption('scale', 'Acordo', LucideIcons.scale),
    AxisIconOption('building2', 'Empresa', LucideIcons.building2),
    AxisIconOption('repeat', 'Assinatura', LucideIcons.repeat),
    AxisIconOption('coins', 'Extras', LucideIcons.coins),
  ];

  static final Map<String, IconData> _map = {
    for (final opt in categoryIcons) opt.key: opt.icon,
  };

  static IconData resolve(String key) {
    return _map[key] ?? LucideIcons.receipt;
  }
}
