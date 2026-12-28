import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../providers/player_provider.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<GameProvider>().loadAllSessions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('积分统计')),
      body: Consumer2<GameProvider, PlayerProvider>(
        builder: (context, game, players, _) {
          final stats = game.allTimeStats;
          final ranked = players.players
              .where((p) => stats.containsKey(p.id))
              .toList()
            ..sort((a, b) => stats[b.id]!.totalScore.compareTo(stats[a.id]!.totalScore));

          if (ranked.isEmpty) {
            return const Center(
              child: Text('暂无对局数据', style: TextStyle(color: Color(0xFF8B7355))),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: ranked.length,
            itemBuilder: (context, index) {
              final p = ranked[index];
              final s = stats[p.id]!;
              final winRate = s.roundsPlayed > 0
                  ? (s.wins * 100 / s.roundsPlayed).toStringAsFixed(0)
                  : '0';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1C1410),
                      Color(0xFF2A1F18),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: index < 3 ? const Color(0xFFC4952A) : const Color(0xFF8B6914),
                    width: index < 3 ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: index < 3
                              ? const Color(0xFFFFD54F)
                              : const Color(0xFF8B7355),
                        ),
                      ),
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: Color(int.parse(p.color.replaceFirst('#', '0xFF'))),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              color: Color(0xFFF5E6C8),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '共 ${s.sessionsPlayed} 场 · ${s.roundsPlayed} 局 · 胜 ${s.wins} 局 · 胜率 $winRate%',
                            style: const TextStyle(color: Color(0xFF8B7355), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${s.totalScore >= 0 ? '+' : ''}${s.totalScore}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: s.totalScore >= 0
                            ? const Color(0xFF66BB6A)
                            : const Color(0xFFE57373),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}