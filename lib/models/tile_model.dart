// Plik: lib/models/tile_model.dart - MINIMALNA POPRAWKA

class Tile {
  final String id;
  int value;
  int x;
  int y;

  int oldX;
  int oldY;

  Tile({
    required this.id,
    required this.value,
    required this.x,
    required this.y,
    int? initialOldX, // Zmieniono, aby przyjmować nullable
    int? initialOldY, // Zmieniono, aby przyjmować nullable
  }) : oldX = initialOldX ?? x, // Jeśli nie podano, użyj aktualnego x
        oldY = initialOldY ?? y;  // Jeśli nie podano, użyj aktualnego y

  Map<String, dynamic> toJson() => {
    'id': id,
    'value': value,
    'x': x,
    'y': y,
    'oldX': oldX,
    'oldY': oldY,
  };

  factory Tile.fromJson(Map<String, dynamic> json) {
    return Tile(
      id: json['id'] as String,
      value: json['value'] as int,
      x: json['x'] as int,
      y: json['y'] as int,
      initialOldX: json['oldX'] as int?, // Odczytaj jako nullable
      initialOldY: json['oldY'] as int?, // Odczytaj jako nullable
      // oldX i oldY zostaną poprawnie ustawione przez logikę w konstruktorze
    );
  }
}