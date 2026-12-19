import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common/widgets/animated_rotation_widget.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import '../../common.dart';
import '../../common/formatter/id_formatter.dart';
import '../../common/widgets/autocomplete.dart';
import '../../common/widgets/peer_tab_page.dart';
import '../../models/platform_model.dart';

// Paleta Dark (Cyber Verde-Agua Neon)
const Color kDarkBg = Color(0xFF050A0E);
const Color kDarkBgCenter = Color(0xFF0B2228);
const Color kDarkCardBg = Color(0xFF09131A);
const Color kDarkAccent = Color(0xFF18E8C8);
const Color kDarkAccentSoft = Color(0xFF64FFDA);
const Color kDarkTextCrisp = Color(0xFFD6FFF7);

// Paleta Light (Clean Tech com Borda Escura + Verde Neon)
const Color kLightBg = Color(0xFFEAF0F4);
const Color kLightBgCenter = Color(0xFFDCE7EE);
const Color kLightCardBg = Color(0xFFFFFFFF);
const Color kLightBorderDark = Color(0xFF0B1922);
const Color kLightNeonTrim = Color(0xFF12E8C5);
const Color kLightAccent = Color(0xFF007965);
const Color kLightAccentSoft = Color(0xFF064E43);
const Color kLightTextCrisp = Color(0xFF07131A);

const String kPrefThemeKey = 'supdesk-ui-theme';

class OnlineStatusWidget extends StatefulWidget {
  const OnlineStatusWidget({
    Key? key,
    this.onSvcStatusChanged,
    this.isDark = true,
  }) : super(key: key);

  final VoidCallback? onSvcStatusChanged;
  final bool isDark;

  @override
  State<OnlineStatusWidget> createState() => _OnlineStatusWidgetState();
}

class _OnlineStatusWidgetState extends State<OnlineStatusWidget> {
  final _svcStopped = Get.find<RxBool>(tag: 'stop-service');
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    _updateTimer = periodic_immediate(const Duration(seconds: 1), () async {
      updateStatus();
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.isDark ? kDarkAccent : kLightAccent;
    final mutedText = widget.isDark
        ? Colors.white.withOpacity(0.65)
        : const Color(0xFF1E293B);

    return Obx(() {
      final isReady =
          !_svcStopped.value && stateGlobal.svcStatus.value == SvcStatus.ready;
      final isConnecting = !_svcStopped.value &&
          stateGlobal.svcStatus.value == SvcStatus.connecting;

      final dotColor = isReady
          ? (widget.isDark ? kDarkAccent : kLightNeonTrim)
          : (isConnecting ? kColorWarn : const Color(0xFFE53935));

      final statusText = _svcStopped.value
          ? translate("Service is not running")
          : isConnecting
              ? translate("connecting_status")
              : isReady
                  ? 'ONLINE \u2022 PRONTO'
                  : translate("not_ready_status");

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 9,
            width: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
              border: widget.isDark
                  ? null
                  : Border.all(color: kLightBorderDark, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: dotColor.withOpacity(0.75),
                  blurRadius: 6,
                )
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: TextStyle(
              fontFamily: 'Consolas',
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: isReady ? accent : mutedText,
              letterSpacing: 1.6,
            ),
          ),
        ],
      );
    });
  }

  updateStatus() async {
    final status =
        jsonDecode(await bind.mainGetConnectStatus()) as Map<String, dynamic>;
    final statusNum = status['status_num'] as int;
    if (statusNum == 0) {
      stateGlobal.svcStatus.value = SvcStatus.connecting;
    } else if (statusNum == -1) {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    } else if (statusNum == 1) {
      stateGlobal.svcStatus.value = SvcStatus.ready;
    } else {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    }
    try {
      stateGlobal.videoConnCount.value = status['video_conn_count'] as int;
    } catch (_) {}
  }
}

/// Clipper para o triangulo inferior esquerdo (Tema Light)
class _BottomLeftDiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Clipper para o triangulo superior direito (Tema Dark)
class _TopRightDiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Pintor da linha de divisao diagonal
class _DiagonalDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = kDarkAccent.withOpacity(0.75)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ConnectionPage extends StatefulWidget {
  const ConnectionPage({Key? key}) : super(key: key);

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<ConnectionPage> with WindowListener {
  final _idController = IDTextEditingController();
  final FocusNode _idFocusNode = FocusNode();
  final TextEditingController _idEditingController = TextEditingController();

  bool isWindowMinimized = false;
  final AllPeersLoader _allPeersLoader = AllPeersLoader();

  bool _loadingTheme = true;
  bool _showFirstTimeSplit = false;
  bool _isDark = true;
  bool _hoverLightSide = false;
  bool _hoverDarkSide = false;

  bool _idCopied = false;
  bool _passCopied = false;
  Timer? _idCopyTimer;
  Timer? _passCopyTimer;

  @override
  void initState() {
    super.initState();
    _allPeersLoader.init(setState);
    _loadSavedTheme();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _allPeersLoader.getAllPeers();
      if (_idController.text.isEmpty) {
        final lastRemoteId = await bind.mainGetLastRemoteId();
        if (lastRemoteId != _idController.id && mounted) {
          setState(() {
            _idController.id = lastRemoteId;
            _idEditingController.text = lastRemoteId;
          });
        }
      }
    });
    Get.put<TextEditingController>(_idEditingController);
    Get.put<IDTextEditingController>(_idController);
    windowManager.addListener(this);
  }

  Future<void> _loadSavedTheme() async {
    try {
      final saved = await bind.mainGetLocalOption(key: kPrefThemeKey);
      if (!mounted) return;
      if (saved == 'light') {
        setState(() {
          _isDark = false;
          _showFirstTimeSplit = false;
          _loadingTheme = false;
        });
      } else if (saved == 'dark') {
        setState(() {
          _isDark = true;
          _showFirstTimeSplit = false;
          _loadingTheme = false;
        });
      } else {
        setState(() {
          _showFirstTimeSplit = true;
          _loadingTheme = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _showFirstTimeSplit = true;
          _loadingTheme = false;
        });
      }
    }
  }

  Future<void> _selectAndSaveTheme(bool dark) async {
    setState(() {
      _isDark = dark;
      _showFirstTimeSplit = false;
    });
    try {
      await bind.mainSetLocalOption(
        key: kPrefThemeKey,
        value: dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _idCopyTimer?.cancel();
    _passCopyTimer?.cancel();
    _idController.dispose();
    windowManager.removeListener(this);
    _allPeersLoader.clear();
    _idFocusNode.dispose();
    _idEditingController.dispose();
    if (Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    if (Get.isRegistered<TextEditingController>()) {
      Get.delete<TextEditingController>();
    }
    super.dispose();
  }

  @override
  void onWindowEvent(String eventName) {
    super.onWindowEvent(eventName);
    if (eventName == 'minimize') {
      isWindowMinimized = true;
    } else if (eventName == 'maximize' || eventName == 'restore') {
      if (isWindowMinimized && isWindows) {
        Get.forceAppUpdate();
      }
      isWindowMinimized = false;
    }
  }

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  void _copyLocalId(String rawId) {
    if (rawId.trim().isEmpty) return;
    Clipboard.setData(ClipboardData(text: rawId));
    showToast(translate("Copied"));
    _idCopyTimer?.cancel();
    setState(() => _idCopied = true);
    _idCopyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _idCopied = false);
    });
  }

  void _copyLocalPassword(String rawPass) {
    if (rawPass.trim().isEmpty) return;
    Clipboard.setData(ClipboardData(text: rawPass));
    showToast(translate("Copied"));
    _passCopyTimer?.cancel();
    setState(() => _passCopied = true);
    _passCopyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _passCopied = false);
    });
  }

  String _formatIdDisplay(String rawId) {
    final clean = rawId.replaceAll(' ', '').trim();
    if (clean.isEmpty) return '--- --- ---';
    if (clean.length == 10) {
      return '${clean.substring(0, 1)} ${clean.substring(1, 4)} ${clean.substring(4, 7)} ${clean.substring(7, 10)}';
    }
    final buffer = StringBuffer();
    for (int i = 0; i < clean.length; i++) {
      if (i > 0 && i % 3 == 0) buffer.write(' ');
      buffer.write(clean[i]);
    }
    return buffer.toString();
  }

  TextStyle _cyberFont({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w900,
    double letterSpacing = 2.5,
    Color? color,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: 'Consolas',
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color ?? (_isDark ? kDarkTextCrisp : kLightTextCrisp),
      shadows: shadows,
    );
  }

  /// Decoracao unificada dos cards:
  /// - Dark: fundo escuro + borda verde-agua neon + glow sutil
  /// - Light: fundo branco + borda escura marcante + contorno/halo verde neon
  BoxDecoration _cyberCardDecoration({
    double radius = 14,
    bool active = true,
  }) {
    if (_isDark) {
      return BoxDecoration(
        color: active
            ? kDarkCardBg.withOpacity(0.95)
            : kDarkCardBg.withOpacity(0.45),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: active
              ? kDarkAccent.withOpacity(0.55)
              : kDarkAccent.withOpacity(0.16),
          width: active ? 1.5 : 1.0,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: kDarkAccent.withOpacity(0.12),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : [],
      );
    } else {
      return BoxDecoration(
        color: active ? kLightCardBg : kLightCardBg.withOpacity(0.85),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: active
              ? kLightBorderDark
              : kLightBorderDark.withOpacity(0.45),
          width: active ? 2.0 : 1.4,
        ),
        boxShadow: [
          // Contorno verde neon ao redor da borda escura
          BoxShadow(
            color: kLightNeonTrim.withOpacity(active ? 0.55 : 0.25),
            blurRadius: active ? 8 : 4,
            spreadRadius: active ? 1.5 : 0.5,
          ),
          BoxShadow(
            color: kLightBorderDark.withOpacity(0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );
    }
  }

  Widget _buildCopyActionButton({
    required bool copied,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    final activeColor = copied
        ? (_isDark ? const Color(0xFF00E676) : const Color(0xFF047857))
        : (_isDark ? kDarkAccent : kLightBorderDark);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: kLightNeonTrim.withOpacity(0.22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 5 : 8,
          ),
          decoration: BoxDecoration(
            color: _isDark
                ? activeColor.withOpacity(copied ? 0.20 : 0.12)
                : (copied
                    ? const Color(0xFFD1FAE5)
                    : kLightNeonTrim.withOpacity(0.22)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: activeColor,
              width: _isDark ? 1.3 : 1.6,
            ),
            boxShadow: _isDark
                ? []
                : [
                    BoxShadow(
                      color: kLightNeonTrim.withOpacity(0.4),
                      blurRadius: 5,
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                copied ? Icons.check_circle_rounded : Icons.copy_rounded,
                size: compact ? 14 : 16,
                color: activeColor,
              ),
              const SizedBox(width: 6),
              Text(
                copied ? 'COPIADO!' : 'COPIAR',
                style: TextStyle(
                  fontFamily: 'Consolas',
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: activeColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFirstTimeDiagonalSplit(BuildContext context) {
    return Stack(
      children: [
        // 1. Metade Inferior Esquerda (TEMA LIGHT)
        ClipPath(
          clipper: _BottomLeftDiagonalClipper(),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hoverLightSide = true),
            onExit: (_) => setState(() => _hoverLightSide = false),
            child: GestureDetector(
              onTap: () => _selectAndSaveTheme(false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                height: double.infinity,
                color: _hoverLightSide ? const Color(0xFFDCE7EE) : kLightBg,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 44, bottom: 48),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: kLightBorderDark,
                          width: _hoverLightSide ? 2.4 : 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: kLightNeonTrim
                                .withOpacity(_hoverLightSide ? 0.75 : 0.45),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.light_mode_rounded,
                                color: kLightAccent,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'TEMA CLARO',
                                style: TextStyle(
                                  fontFamily: 'WorkSans',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                  color: kLightTextCrisp,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Borda escura com destaque neon em fundo claro',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // 2. Metade Superior Direita (TEMA DARK)
        ClipPath(
          clipper: _TopRightDiagonalClipper(),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hoverDarkSide = true),
            onExit: (_) => setState(() => _hoverDarkSide = false),
            child: GestureDetector(
              onTap: () => _selectAndSaveTheme(true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                height: double.infinity,
                color: _hoverDarkSide ? const Color(0xFF0A161E) : kDarkBg,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 48, right: 44),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 18),
                      decoration: BoxDecoration(
                        color: kDarkCardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: kDarkAccent
                              .withOpacity(_hoverDarkSide ? 0.95 : 0.55),
                          width: _hoverDarkSide ? 2.2 : 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: kDarkAccent
                                .withOpacity(_hoverDarkSide ? 0.25 : 0.12),
                            blurRadius: 22,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'TEMA ESCURO',
                                style: TextStyle(
                                  fontFamily: 'WorkSans',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                  color: kDarkTextCrisp,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.dark_mode_rounded,
                                color: kDarkAccent,
                                size: 28,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Estilo cyber neon escuro confort\u00E1vel para os olhos',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        IgnorePointer(
          child: CustomPaint(
            size: Size.infinite,
            painter: _DiagonalDividerPainter(),
          ),
        ),
        IgnorePointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF09131A),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: kDarkAccent, width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: const Text(
                'SUPDESK  \u2022  ESCOLHA SEU TEMA',
                style: TextStyle(
                  fontFamily: 'WorkSans',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.0,
                  color: kDarkTextCrisp,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingTheme) {
      return Container(color: kDarkBg);
    }
    if (_showFirstTimeSplit) {
      return _buildFirstTimeDiagonalSplit(context);
    }

    final isOutgoingOnly = bind.isOutgoingOnly();
    final isIncomingOnly = bind.isIncomingOnly();

    final bgMain = _isDark ? kDarkBg : kLightBg;
    final bgCenter = _isDark ? kDarkBgCenter : kLightBgCenter;
    final accent = _isDark ? kDarkAccent : kLightAccent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.0, -0.55),
          radius: 1.25,
          colors: [bgCenter, bgMain],
        ),
      ),
      child: Stack(
        children: [
          // Botao no canto superior esquerdo para alternar Light / Dark
          Positioned(
            top: 12,
            left: 16,
            child: Tooltip(
              message: _isDark
                  ? 'Mudar para Tema Claro'
                  : 'Mudar para Tema Escuro',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _selectAndSaveTheme(!_isDark),
                  hoverColor: kLightNeonTrim.withOpacity(0.18),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: _isDark
                        ? BoxDecoration(
                            color: kDarkCardBg.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: kDarkAccent.withOpacity(0.45),
                              width: 1.4,
                            ),
                          )
                        : BoxDecoration(
                            color: kLightCardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: kLightBorderDark,
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: kLightNeonTrim.withOpacity(0.55),
                                blurRadius: 7,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 16,
                          color: _isDark ? kDarkAccent : kLightBorderDark,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _isDark ? 'LIGHT' : 'DARK',
                          style: TextStyle(
                            fontFamily: 'Consolas',
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.3,
                            color: _isDark ? kDarkAccent : kLightBorderDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Botao de configuracoes no canto superior direito
          Positioned(
            top: 12,
            right: 16,
            child: Tooltip(
              message: translate('Settings'),
              child: IconButton(
                onPressed: DesktopTabPage.onAddSetting,
                icon: Icon(
                  Icons.tune_rounded,
                  color: _isDark ? accent.withOpacity(0.85) : kLightBorderDark,
                  size: 23,
                ),
                hoverColor: kLightNeonTrim.withOpacity(0.18),
              ),
            ),
          ),

          Column(
            children: [
              if (!isOutgoingOnly)
                Padding(
                  padding: const EdgeInsets.only(top: 24, left: 24, right: 24),
                  child: Center(child: _buildTopLocalIdHero(context)),
                ),
              if (!isIncomingOnly)
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildRemoteConnectBox(context),
                          const SizedBox(height: 36),
                          _buildFiveRecentSquares(context),
                        ],
                      ),
                    ),
                  ),
                )
              else
                const Spacer(),
              if (!isIncomingOnly && !isOutgoingOnly)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    color: _isDark
                        ? const Color(0xFF03070A).withOpacity(0.92)
                        : Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: _isDark
                            ? kDarkAccent.withOpacity(0.2)
                            : kLightBorderDark,
                        width: _isDark ? 1.0 : 1.6,
                      ),
                    ),
                    boxShadow: _isDark
                        ? []
                        : [
                            BoxShadow(
                              color: kLightNeonTrim.withOpacity(0.35),
                              blurRadius: 8,
                            ),
                          ],
                  ),
                  child: Center(child: OnlineStatusWidget(isDark: _isDark)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopLocalIdHero(BuildContext context) {
    final accent = _isDark ? kDarkAccent : kLightAccent;
    final accentSoft = _isDark ? kDarkAccentSoft : kLightAccentSoft;
    final crispText = _isDark ? kDarkTextCrisp : kLightTextCrisp;
    final labelMuted = _isDark
        ? Colors.white.withOpacity(0.65)
        : const Color(0xFF1E293B);

    return Consumer<ServerModel>(
      builder: (context, model, _) {
        final formattedId = _formatIdDisplay(model.serverId.text);
        final showOneTime = model.approveMode != 'click' &&
            model.verificationMethod != kUsePermanentPassword;
        final hasPassword = model.serverPasswd.text.isNotEmpty;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'SUPDESK',
              style: TextStyle(
                fontFamily: 'WorkSans',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: 8.5,
                color: _isDark ? accentSoft.withOpacity(0.85) : kLightBorderDark,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 100,
              height: 2.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    _isDark ? accent.withOpacity(0.6) : kLightNeonTrim,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'ID DE ACESSO',
              style: _cyberFont(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 4.0,
                color: labelMuted,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(28, 14, 18, 14),
              decoration: _cyberCardDecoration(radius: 14, active: true),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => _copyLocalId(model.serverId.text),
                    child: Text(
                      formattedId,
                      style: _cyberFont(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4.0,
                        color: crispText,
                        shadows: _isDark
                            ? [
                                Shadow(
                                  color: accent.withOpacity(0.45),
                                  blurRadius: 6,
                                ),
                              ]
                            : [],
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  _buildCopyActionButton(
                    copied: _idCopied,
                    onTap: () => _copyLocalId(model.serverId.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 7, 10, 7),
              decoration: _cyberCardDecoration(radius: 12, active: true),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 17,
                    color: _isDark ? accent : kLightBorderDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'SENHA:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: labelMuted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      if (showOneTime && hasPassword) {
                        _copyLocalPassword(model.serverPasswd.text);
                      }
                    },
                    child: Text(
                      !hasPassword
                          ? '\u2022\u2022\u2022\u2022\u2022\u2022'
                          : model.serverPasswd.text,
                      style: _cyberFont(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.5,
                        color: crispText,
                      ),
                    ),
                  ),
                  if (showOneTime && hasPassword) ...[
                    const SizedBox(width: 14),
                    _buildCopyActionButton(
                      copied: _passCopied,
                      compact: true,
                      onTap: () => _copyLocalPassword(model.serverPasswd.text),
                    ),
                  ],
                  if (showOneTime) ...[
                    const SizedBox(width: 10),
                    AnimatedRotationWidget(
                      onPressed: () => bind.mainUpdateTemporaryPassword(),
                      child: Tooltip(
                        message: translate('Refresh Password'),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 19,
                          color: _isDark ? accent : kLightBorderDark,
                        ),
                      ),
                    ),
                  ],
                  if (!bind.isDisableSettings()) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => DesktopSettingPage.switch2page(
                          SettingsTabKey.safety),
                      child: Tooltip(
                        message: translate('Change Password'),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: _isDark ? accent : kLightBorderDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRemoteConnectBox(BuildContext context) {
    final accent = _isDark ? kDarkAccent : kLightAccent;
    final inputBg = _isDark ? kDarkBg : const Color(0xFFF8FAFC);
    final crispText = _isDark ? kDarkTextCrisp : kLightTextCrisp;
    final titleColor = _isDark
        ? Colors.white.withOpacity(0.85)
        : kLightBorderDark;
    final hintColor = _isDark
        ? Colors.white.withOpacity(0.38)
        : const Color(0xFF64748B);

    return Container(
      width: 470,
      padding: const EdgeInsets.all(22),
      decoration: _cyberCardDecoration(radius: 14, active: true),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'CONEX\u00C3O REMOTA',
            style: _cyberFont(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 3.5,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: _isDark
                      ? null
                      : BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: kLightNeonTrim.withOpacity(0.45),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                  child: TextField(
                    controller: _idEditingController,
                    focusNode: _idFocusNode,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: _cyberFont(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.5,
                      color: crispText,
                    ),
                    cursorColor: _isDark ? accent : kLightBorderDark,
                    inputFormatters: [IDTextInputFormatter()],
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: inputBg,
                      hintText: 'Digite o ID remoto',
                      hintStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: hintColor,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _isDark
                              ? kDarkAccent.withOpacity(0.35)
                              : kLightBorderDark,
                          width: _isDark ? 1.2 : 1.8,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _isDark ? kDarkAccent : kLightBorderDark,
                          width: 2.2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    onChanged: (v) {
                      _idController.id = v;
                    },
                    onSubmitted: (_) => onConnect(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 52,
                decoration: _isDark
                    ? null
                    : BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: kLightNeonTrim.withOpacity(0.55),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                child: ElevatedButton(
                  onPressed: onConnect,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isDark ? kDarkAccent : kLightBorderDark,
                    foregroundColor: _isDark ? kDarkBg : kLightNeonTrim,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    side: _isDark
                        ? BorderSide.none
                        : const BorderSide(color: kLightNeonTrim, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Icon(Icons.bolt_rounded, size: 28),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFiveRecentSquares(BuildContext context) {
    final recentPeers = _allPeersLoader.peers.take(5).toList();
    final accent = _isDark ? kDarkAccent : kLightAccent;
    final slotLabelColor = _isDark
        ? Colors.white.withOpacity(0.68)
        : kLightBorderDark;
    final slotIdColor = _isDark
        ? Colors.white.withOpacity(0.75)
        : kLightTextCrisp;
    final emptyColor = _isDark
        ? Colors.white.withOpacity(0.45)
        : const Color(0xFF475569);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),
        Text(
          '\u00DALTIMAS CONEX\u00D5ES',
          style: _cyberFont(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.8,
            color: _isDark
                ? Colors.white.withOpacity(0.76)
                : kLightBorderDark,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: List.generate(5, (index) {
            final hasPeer = index < recentPeers.length;
            final peer = hasPeer ? recentPeers[index] : null;
            final displayId =
                hasPeer ? _formatIdDisplay(peer!.id) : '--- --- ---';
            final label = hasPeer
                ? (peer!.alias.isNotEmpty
                    ? peer.alias
                    : (peer.hostname.isNotEmpty
                        ? peer.hostname
                        : 'SLOT 0${index + 1}'))
                : 'VAZIO 0${index + 1}';

            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: hasPeer
                  ? () {
                      setState(() {
                        _idController.id = peer!.id;
                        _idEditingController.text = _formatIdDisplay(peer.id);
                      });
                    }
                  : null,
              onDoubleTap: hasPeer
                  ? () {
                      setState(() {
                        _idController.id = peer!.id;
                        _idEditingController.text = _formatIdDisplay(peer.id);
                      });
                      onConnect();
                    }
                  : null,
              child: Tooltip(
                message: hasPeer
                    ? 'Clique para preencher \u2022 Duplo clique para conectar'
                    : 'Nenhuma conex\u00E3o neste slot',
                child: Container(
                  width: 148,
                  height: 88,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: _cyberCardDecoration(
                    radius: 12,
                    active: hasPeer,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            hasPeer
                                ? Icons.desktop_windows_rounded
                                : Icons.add_to_queue_rounded,
                            size: 15,
                            color: hasPeer
                                ? (_isDark ? accent : kLightBorderDark)
                                : emptyColor,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              label.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Consolas',
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                color: hasPeer ? slotLabelColor : emptyColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          displayId,
                          style: _cyberFont(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                            color: hasPeer ? slotIdColor : emptyColor,
                            shadows: (hasPeer && _isDark)
                                ? [
                                    Shadow(
                                      color: accent.withOpacity(0.3),
                                      blurRadius: 4,
                                    ),
                                  ]
                                : [],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  void onConnect() {
    final id = _idEditingController.text.replaceAll(' ', '').trim();
    if (id.isNotEmpty) {
      _idController.id = id;
    }
    connect(context, _idController.id);
  }
}