import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/members_screen.dart';
import 'screens/scanner_screen.dart';
import 'services/attendance_service.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final attendanceService = AttendanceService();
  await attendanceService.initialize();

  runApp(CnestAttendanceApp(attendanceService: attendanceService));
}

class CnestAttendanceApp extends StatelessWidget {
  final AttendanceService attendanceService;

  const CnestAttendanceApp({super.key, required this.attendanceService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppConstants.primaryNavy,
          primary: AppConstants.primaryNavy,
          secondary: AppConstants.primaryBlue,
          surface: AppConstants.cardBackground,
        ),
        scaffoldBackgroundColor: AppConstants.backgroundLight,
        fontFamily: 'Roboto',
      ),
      home: MainShell(attendanceService: attendanceService),
    );
  }
}

class MainShell extends StatefulWidget {
  final AttendanceService attendanceService;

  const MainShell({super.key, required this.attendanceService});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  String? _initialTeamFilter;

  void _navigateToTab(int index, {String? teamFilter}) {
    setState(() {
      _currentIndex = index;
      if (index == 2) {
        _initialTeamFilter = teamFilter;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.attendanceService,
      builder: (context, _) {
        if (widget.attendanceService.isLoading) {
          return const Scaffold(
            backgroundColor: AppConstants.backgroundLight,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppConstants.primaryNavy),
                  SizedBox(height: 16),
                  Text(
                    'Loading CNEST Member Database...',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (widget.attendanceService.errorMessage != null) {
          return Scaffold(
            backgroundColor: AppConstants.backgroundLight,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: AppConstants.absentRed,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Workbook Initialization Error',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppConstants.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.attendanceService.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => widget.attendanceService.initialize(),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppConstants.primaryNavy,
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry Loading Excel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          body: switch (_currentIndex) {
            0 => HomeScreen(
              attendanceService: widget.attendanceService,
              onNavigateToScanner: () => _navigateToTab(1),
              onNavigateToMembers: (team) =>
                  _navigateToTab(2, teamFilter: team),
              onNavigateToHistory: () => _navigateToTab(3),
            ),
            1 => ScannerScreen(
              attendanceService: widget.attendanceService,
              onCloseScanner: () => _navigateToTab(0),
            ),
            2 => MembersScreen(
              attendanceService: widget.attendanceService,
              initialTeamFilter: _initialTeamFilter,
            ),
            3 => HistoryScreen(attendanceService: widget.attendanceService),
            _ => HomeScreen(
              attendanceService: widget.attendanceService,
              onNavigateToScanner: () => _navigateToTab(1),
              onNavigateToMembers: (team) =>
                  _navigateToTab(2, teamFilter: team),
              onNavigateToHistory: () => _navigateToTab(3),
            ),
          },
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppConstants.borderSubtle, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) => _navigateToTab(idx),
              backgroundColor: AppConstants.cardBackground,
              indicatorColor: AppConstants.lightBlueSurface,
              elevation: 0,
              height: 66,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: AppConstants.primaryNavy,
                  ),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _currentIndex == 1
                          ? AppConstants.primaryNavy
                          : AppConstants.lightBlueSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.qr_code_scanner_rounded,
                      color: _currentIndex == 1
                          ? Colors.white
                          : AppConstants.primaryBlue,
                    ),
                  ),
                  label: 'Scan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.people_outline_rounded),
                  selectedIcon: Icon(
                    Icons.people_alt_rounded,
                    color: AppConstants.primaryNavy,
                  ),
                  label: 'Members',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(
                    Icons.history_rounded,
                    color: AppConstants.primaryNavy,
                  ),
                  label: 'History',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
