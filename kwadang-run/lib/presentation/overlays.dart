/// 게임 위에 뜨는 Flutter 화면: 메뉴 버튼, 기록 랭킹, 함정 도감.
library;

import 'package:material_ui/material_ui.dart';

import '../domain/catalog.dart';
import 'kwadang_game.dart';

const _bg = Color(0xFF24142B), _panel = Color(0xFF341D3D), _line = Color(0xFF5A3864);
const _ink = Color(0xFFFFF1E0), _soft = Color(0xFFD9C3D6), _acc = Color(0xFFFFD23F), _dim = Color(0xFF8F7590);

TextStyle _jua(double size, [Color color = _ink]) => TextStyle(fontFamily: 'Jua', fontSize: size, color: color);

/// 시작 화면과 죽음 화면 오른쪽 위의 버튼 두 개.
class MenuOverlay extends StatelessWidget {
  const MenuOverlay(this.game, {super.key});
  final KwadangGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MenuButton(label: '기록 랭킹', onTap: () => game.overlays.add(KwadangGame.rankOverlay)),
              const SizedBox(width: 10),
              _MenuButton(label: '함정 도감', onTap: () => game.overlays.add(KwadangGame.dexOverlay)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _line, width: 2)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(label, style: _jua(18)),
          ),
        ),
      ),
    );
  }
}

/// 공통 틀: 어두운 판과 닫기 버튼.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.title, required this.onClose, required this.child});
  final String title;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _bg.withValues(alpha: 0.96),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: _jua(26, _acc))),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close, color: _ink),
                    tooltip: '닫기',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class RankOverlay extends StatefulWidget {
  const RankOverlay(this.game, {super.key});
  final KwadangGame game;

  @override
  State<RankOverlay> createState() => _RankOverlayState();
}

class _RankOverlayState extends State<RankOverlay> {
  late final TextEditingController _nick = TextEditingController(text: widget.game.records.nick);

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  void _save() {
    widget.game.records.setNick(_nick.text);
    widget.game.repo.save(widget.game.records);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.game.records;
    final ranks = r.ranks;
    return _Sheet(
      title: '기록 랭킹',
      onClose: () {
        _save();
        widget.game.overlays.remove(KwadangGame.rankOverlay);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('이 기기에서 달린 기록 중 상위 10개예요.', style: TextStyle(color: _soft, fontSize: 14)),
                const SizedBox(height: 12),
                TextField(
                  controller: _nick,
                  maxLength: 8,
                  style: const TextStyle(color: _ink),
                  decoration: const InputDecoration(
                    labelText: '닉네임',
                    labelStyle: TextStyle(color: _soft),
                    counterStyle: TextStyle(color: _dim),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: _line, width: 2)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: _acc, width: 2)),
                  ),
                  onSubmitted: (_) => _save(),
                  onChanged: (_) => _save(),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: ranks.isEmpty
                      ? null
                      : () {
                          setState(() => r.ranks = []);
                          widget.game.repo.save(r);
                        },
                  style: OutlinedButton.styleFrom(foregroundColor: _ink, side: const BorderSide(color: _line, width: 2)),
                  child: const Text('랭킹 지우기'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: ranks.isEmpty
                ? Text('아직 기록이 없어요. 한 판 달려 보세요!', style: _jua(18, _soft))
                : ListView.separated(
                    itemCount: ranks.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFF3D2747)),
                    itemBuilder: (_, i) {
                      final e = ranks[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                        child: Row(
                          children: [
                            SizedBox(width: 40, child: Text('${i + 1}', style: _jua(20, _acc))),
                            Expanded(child: Text(e.name, style: const TextStyle(color: _ink, fontSize: 16))),
                            SizedBox(width: 80, child: Text('${e.score}', textAlign: TextAlign.right, style: const TextStyle(color: _ink, fontSize: 16))),
                            SizedBox(width: 80, child: Text('${e.meters}m', textAlign: TextAlign.right, style: const TextStyle(color: _soft, fontSize: 14))),
                            SizedBox(width: 60, child: Text(e.date, textAlign: TextAlign.right, style: const TextStyle(color: _soft, fontSize: 14))),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class DexOverlay extends StatelessWidget {
  const DexOverlay(this.game, {super.key});
  final KwadangGame game;

  @override
  Widget build(BuildContext context) {
    final dex = game.records.dex;
    return _Sheet(
      title: '함정 도감 ${dex.length}/${TrapKind.values.length}',
      onClose: () => game.overlays.remove(KwadangGame.dexOverlay),
      child: GridView.extent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
        children: [
          for (final k in TrapKind.values)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: dex.contains(k) ? _acc : Colors.transparent, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dex.contains(k) ? traps[k]!.name : '???', style: _jua(19, dex.contains(k) ? _acc : _dim)),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      dex.contains(k) ? traps[k]!.tip : '${traps[k]!.at}m 근처에서 만나요',
                      style: const TextStyle(color: _soft, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
