class AppData {
  // Composição nutricional e preços estimados em reais, por 100 g.
  // Fontes: TACO (4ª edição) e USDA FoodData Central (SR Legacy).
  static const tabelaAlimentos = <Map<String, dynamic>>[
    // TACO 317: salmão sem pele, grelhado.
    {
      'nome': 'Salmão',
      'categoria': 'proteina',
      'calorias': 243,
      'proteina': 26.1,
      'carbo': 0,
      'gorduras': 14.5,
      'preco': 12.00,
    },
    // USDA 175177: tilápia cozida em calor seco.
    {
      'nome': 'Tilápia',
      'categoria': 'proteina',
      'calorias': 128,
      'proteina': 26.15,
      'carbo': 0,
      'gorduras': 2.65,
      'preco': 4.00,
    },
    // TACO 377: patinho sem gordura, grelhado.
    {
      'nome': 'Patinho (Carne Magra)',
      'categoria': 'proteina',
      'calorias': 219,
      'proteina': 35.9,
      'carbo': 0,
      'gorduras': 7.3,
      'preco': 4.50,
    },
    // TACO 408: peito de frango sem pele, cozido.
    {
      'nome': 'Peito de Frango',
      'categoria': 'proteina',
      'calorias': 163,
      'proteina': 31.5,
      'carbo': 0,
      'gorduras': 3.2,
      'preco': 2.00,
    },
    // TACO 432: lombo suíno assado.
    {
      'nome': 'Lombo Suíno',
      'categoria': 'proteina',
      'calorias': 210,
      'proteina': 35.7,
      'carbo': 0,
      'gorduras': 6.4,
      'preco': 2.50,
    },
    // TACO 488: ovo inteiro cozido.
    {
      'nome': 'Ovo Cozido',
      'categoria': 'proteina',
      'calorias': 146,
      'proteina': 13.3,
      'carbo': 0.6,
      'gorduras': 9.5,
      'preco': 1.50,
    },
    // USDA 168917.
    {
      'nome': 'Quinoa Cozida',
      'categoria': 'carbo',
      'calorias': 120,
      'proteina': 4.4,
      'carbo': 21.3,
      'gorduras': 1.92,
      'preco': 6.00,
    },
    // TACO 1.
    {
      'nome': 'Arroz Integral Cozido',
      'categoria': 'carbo',
      'calorias': 124,
      'proteina': 2.6,
      'carbo': 25.8,
      'gorduras': 1.0,
      'preco': 0.80,
    },
    // USDA 168910.
    {
      'nome': 'Macarrão Integral Cozido',
      'categoria': 'carbo',
      'calorias': 149,
      'proteina': 5.99,
      'carbo': 30.07,
      'gorduras': 1.71,
      'preco': 1.20,
    },
    // TACO 129.
    {
      'nome': 'Mandioca Cozida',
      'categoria': 'carbo',
      'calorias': 125,
      'proteina': 0.6,
      'carbo': 30.1,
      'gorduras': 0.3,
      'preco': 0.60,
    },
    // TACO 88.
    {
      'nome': 'Batata Doce Cozida',
      'categoria': 'carbo',
      'calorias': 77,
      'proteina': 0.6,
      'carbo': 18.4,
      'gorduras': 0.1,
      'preco': 0.50,
    },
  ];
}