import 'package:flutter/material.dart';
import '../models/app_config.dart';
import '../services/config_service.dart';
import '../services/app_banner_service.dart';
import 'widgets/supabase_config_form.dart';

class HostingWizard extends StatefulWidget {
  final Future<String?> Function(AppConfig config) onValidate;
  final void Function(AppConfig config) onComplete;
  final ConfigService configService;

  const HostingWizard({
    super.key,
    required this.onValidate,
    required this.onComplete,
    required this.configService,
  });

  @override
  State<HostingWizard> createState() => _HostingWizardState();
}

class _HostingWizardState extends State<HostingWizard> {
  BackendType? _selectedType;
  int _currentStep = 0;
  bool _isValidating = false;

  // Controllers for Supabase (Cloud or Self-Hosted)
  final _sbUrlCtrl = TextEditingController(text: 'http://localhost:54321');
  final _sbAnonKeyCtrl = TextEditingController();
  final _sbFormKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _sbUrlCtrl.dispose();
    _sbAnonKeyCtrl.dispose();
    super.dispose();
  }

  void _selectType(BackendType type) {
    setState(() {
      _selectedType = type;
      _currentStep = 1;
    });
  }

  Future<void> _testAndSave() async {
    if (_selectedType == null) return;

    setState(() {
      _isValidating = true;
    });

    AppConfig config;

    if (_selectedType == BackendType.managed) {
      config = AppConfig(backendType: BackendType.managed);
    } else {
      if (!_sbFormKey.currentState!.validate()) {
        setState(() => _isValidating = false);
        return;
      }
      config = AppConfig(
        backendType: BackendType.customSupabase,
        supabaseUrl: _sbUrlCtrl.text.trim(),
        supabaseAnonKey: _sbAnonKeyCtrl.text.trim(),
      );
    }

    // Validate config with parent onValidate callback
    final errorMsg = await widget.onValidate(config);

    if (errorMsg == null) {
      // Save configuration only if validation succeeded!
      await widget.configService.saveConfig(config);

      if (mounted) {
        AppBannerService.showSuccess(
          context,
          'Configuration saved successfully!',
          title: 'Success',
        );
      }

      widget.onComplete(config);
    } else {
      if (mounted) {
        AppBannerService.showError(
          context,
          'Validation failed: $errorMsg',
          title: 'Validation Failed',
        );
        setState(() => _isValidating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 24.0,
                ),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colorScheme.onSurface.withValues(
                        alpha: isDark ? 0.08 : 0.12,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.3 : 0.06,
                        ),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _currentStep == 0
                        ? _buildSelectionStep(context)
                        : _buildConfigStep(context),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_isValidating) ...[
          const ModalBarrier(dismissible: false, color: Colors.black54),
          Center(
            child: Material(
              type: MaterialType.transparency,
              child: Card(
                color: colorScheme.surface,
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colorScheme.onSurface.withValues(
                      alpha: isDark ? 0.08 : 0.12,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40.0,
                    vertical: 32.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: _getThemeColor()),
                      const SizedBox(height: 24),
                      Text(
                        _selectedType == BackendType.customSupabase
                            ? 'Validating Supabase Connection...'
                            : 'Initializing Cloud Services...',
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSelectionStep(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      key: const ValueKey('selection-step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose Data Storage',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Select where your application data will be stored. You can use our default managed cloud or connect your own Supabase project / self-hosted server.',
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 24),
        _buildSelectionCard(
          context: context,
          type: BackendType.managed,
          title: 'Our Managed Cloud',
          subtitle: 'Supabase Cloud',
          description: 'Fully hosted and managed by our organization.',
          color: const Color(0xFF6366F1),
          difficulty: 'Easy',
          difficultyColor: const Color(0xFF34D399),
        ),
        const SizedBox(height: 14),
        _buildSelectionCard(
          context: context,
          type: BackendType.customSupabase,
          title: 'Your Own Supabase Server',
          subtitle: 'Supabase Cloud or Docker VPS',
          description:
              'Connect your supabase.com project or self-hosted server.',
          color: const Color(0xFF3ECF8E),
          difficulty: 'Flexible',
          difficultyColor: const Color(0xFF3ECF8E),
        ),
      ],
    );
  }

  Widget _buildSelectionCard({
    required BuildContext context,
    required BackendType type,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
    required String difficulty,
    required Color difficultyColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: () => _selectType(type),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF262626)
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.onSurface.withValues(
              alpha: isDark ? 0.08 : 0.12,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Icon(
                type == BackendType.managed
                    ? Icons.cloud_done_rounded
                    : Icons.dns_rounded,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: difficultyColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: difficultyColor.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          difficulty,
                          style: TextStyle(
                            color: difficultyColor,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: color.withValues(alpha: 0.85),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        ' • ',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.4,
                          ),
                          fontSize: 11,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          description,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: colorScheme.onSurfaceVariant,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigStep(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryColor = _getThemeColor();
    final buttonTextColor =
        ThemeData.estimateBrightnessForColor(primaryColor) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Column(
      key: const ValueKey('config-step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
              onPressed: () {
                setState(() {
                  _currentStep = 0;
                });
              },
            ),
            Text(
              'Configure Backend',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (_selectedType == BackendType.customSupabase)
          SupabaseConfigForm(
            formKey: _sbFormKey,
            urlCtrl: _sbUrlCtrl,
            anonKeyCtrl: _sbAnonKeyCtrl,
          ),
        if (_selectedType == BackendType.managed)
          _buildManagedConfirmation(context),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: buttonTextColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: _isValidating ? null : _testAndSave,
            child: Text(
              _selectedType == BackendType.managed
                  ? 'Confirm & Continue'
                  : 'Test & Save Configuration',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: buttonTextColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _getThemeColor() {
    return Theme.of(context).colorScheme.primary;
  }

  Widget _buildManagedConfirmation(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF6366F1).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF818CF8)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'You have selected the fully managed cloud backend. No setup or external configuration is required.',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
