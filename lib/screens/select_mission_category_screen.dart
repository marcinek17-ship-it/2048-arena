// Plik: lib/screens/select_mission_category_screen.dart

import 'package:flutter/material.dart';
// import 'package:provider/provider.dart'; // Na razie niepotrzebny
import '../services/mission_manager.dart'; // Dla MissionCategoryType
import '../widgets/click_sound.dart';
import 'missions_screen.dart'; // Aby nawigować do ekranu misji

class SelectMissionCategoryScreen extends StatelessWidget {
  const SelectMissionCategoryScreen({super.key});

  void _navigateToMissionsScreen(
      BuildContext context, MissionCategoryType categoryType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MissionsScreen(
          // Przekazujemy wybraną kategorię do MissionsScreen
          selectedCategoryType: categoryType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wybierz Kategorię Misji'),
        // Jeśli ten ekran jest głównym punktem wejścia do misji,
        // przycisk wstecz może nie być potrzebny (jest automatycznie dodawany przez Navigator.push)
        // Jeśli jednak chcesz go jawnie, np. aby wrócić do menu głównego:
        // leading: IconButton(
        //   icon: const Icon(Icons.arrow_back),
        //   onPressed: () => Navigator.of(context).pop(),
        // ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          // Wyśrodkowanie kolumny na ekranie
          child: SingleChildScrollView(
            // Na wypadek, gdyby kategorii było więcej
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ElevatedButton.icon(
                  icon: const Icon(
                      Icons.grid_3x3_outlined), // Ikony można dostosować
                  label: const Text('Misje Planszy 3x3'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    textStyle: const TextStyle(fontSize: 18),
                    // Można dodać backgroundColor, foregroundColor itp.
                  ),
                  onPressed: withClickSound(() {
                    _navigateToMissionsScreen(
                        context, MissionCategoryType.board3x3);
                  }),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.grid_4x4_outlined),
                  label: const Text('Misje Planszy 4x4'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                  onPressed: withClickSound(() {
                    _navigateToMissionsScreen(
                        context, MissionCategoryType.board4x4);
                  }),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.grid_on_outlined),
                  label: const Text('Misje Planszy 5x5'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                  onPressed: withClickSound(() {
                    _navigateToMissionsScreen(
                        context, MissionCategoryType.board5x5);
                  }),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.public_outlined),
                  label: const Text('Misje Ogólne'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                  onPressed: withClickSound(() {
                    _navigateToMissionsScreen(
                        context, MissionCategoryType.general);
                  }),
                ),
                // Można dodać więcej kategorii w przyszłości
                // const SizedBox(height: 20),
                // ElevatedButton.icon(
                //   icon: const Icon(Icons.event_available_outlined),
                //   label: const Text('Misje Wydarzeń Specjalnych'),
                //   style: ElevatedButton.styleFrom(
                //     padding: const EdgeInsets.symmetric(vertical: 16.0),
                //     textStyle: const TextStyle(fontSize: 18),
                //     backgroundColor: Colors.deepPurple,
                //     foregroundColor: Colors.white,
                //   ),
                //   onPressed: () {
                //     // _navigateToMissionsScreen(context, MissionCategoryType.events); // Gdyby istniała
                //   },
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
