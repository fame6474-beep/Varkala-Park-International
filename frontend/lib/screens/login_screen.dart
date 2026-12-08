import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/pos_store.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _pinController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _useEmailMode = false;
  AppUser? _selectedStaff;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitPin(String pin) async {
    final ok = await context.read<POSStore>().loginWithPin(pin);
    if (!ok && mounted) {
      setState(() => _error = 'Wrong PIN. Enter your assigned 4-digit PIN.');
    }
  }

  Future<void> _submitEmail() async {
    final err = await context.read<POSStore>().loginWithEmail(
          _emailController.text.trim(),
          _passwordController.text,
        );
    if (err != null && mounted) {
      setState(() => _error = err);
    }
  }

  void _tapDigit(String digit) {
    if (_pinController.text.length >= 4) return;
    setState(() {
      _error = null;
      _pinController.text = '${_pinController.text}$digit';
    });
    if (_pinController.text.length == 4) {
      _submitPin(_pinController.text);
    }
  }

  void _backspaceDigit() {
    if (_pinController.text.isEmpty) return;
    setState(() {
      _error = null;
      _pinController.text =
          _pinController.text.substring(0, _pinController.text.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<POSStore>();
    final isWide = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isWide ? 820 : 500),
            child: Card(
              color: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 24),
                    decoration: const BoxDecoration(
                      color: Color(0xFFC62828),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFC107),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.local_bar_rounded,
                                size: 32,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  store.storeProfile.hotelName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const Text(
                                  'Bar & Restaurant Billing Counter',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFFEF3C7),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                size: 16,
                                color: Color(0xFF15803D),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                store.firebase.isConnected
                                    ? 'Live Sync On'
                                    : 'POS Ready',
                                style: const TextStyle(
                                  color: Color(0xFF15803D),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: _buildPinOrEmailPane(store),
                              ),
                              const SizedBox(width: 24),
                              Container(
                                  width: 1.5,
                                  height: 360,
                                  color: const Color(0xFFE2E8F0)),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 5,
                                child: _buildQuickRolesPane(store),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildPinOrEmailPane(store),
                              const SizedBox(height: 18),
                              const Divider(),
                              const SizedBox(height: 12),
                              _buildQuickRolesPane(store),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinOrEmailPane(POSStore store) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              icon: Icon(Icons.pin, size: 18),
              label: Text('Use 4-Digit PIN'),
            ),
            ButtonSegment(
              value: true,
              icon: Icon(Icons.email_outlined, size: 18),
              label: Text('Use Email'),
            ),
          ],
          selected: {_useEmailMode},
          onSelectionChanged: (val) {
            setState(() {
              _useEmailMode = val.first;
              _error = null;
            });
          },
        ),
        const SizedBox(height: 14),
        if (!_useEmailMode) ...[
          if (_selectedStaff != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFB45309)),
                ),
                child: Text(
                  'Signing in: ${_selectedStaff!.name} (${_selectedStaff!.role.label})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ),
          TextField(
            controller: _pinController,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              letterSpacing: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
            decoration: InputDecoration(
              hintText: '• • • •',
              counterText: '',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF94A3B8),
                  width: 2,
                ),
              ),
            ),
            onSubmitted: _submitPin,
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            childAspectRatio: 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              ...['1', '2', '3', '4', '5', '6', '7', '8', '9'].map(
                (d) => OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFF8FAFC),
                    foregroundColor: const Color(0xFF111827),
                    side: const BorderSide(
                      color: Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                  ),
                  onPressed: () => _tapDigit(d),
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFFEE2E2),
                  foregroundColor: const Color(0xFFB91C1C),
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                ),
                onPressed: () => setState(() {
                  _pinController.clear();
                  _error = null;
                }),
                child: const Text(
                  'Clear',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFF8FAFC),
                  foregroundColor: const Color(0xFF111827),
                  side: const BorderSide(
                    color: Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
                onPressed: () => _tapDigit('0'),
                child: const Text(
                  '0',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFFEF3C7),
                  foregroundColor: const Color(0xFF92400E),
                  side: const BorderSide(color: Color(0xFFFCD34D)),
                ),
                onPressed: _backspaceDigit,
                child: const Text(
                  '⌫ Back',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 50),
              ),
              icon: const Icon(Icons.lock_open, size: 22),
              onPressed: () => _submitPin(_pinController.text),
              label: const Text(
                'Open Billing Counter',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ] else ...[
          TextField(
            controller: _emailController,
            style: const TextStyle(fontSize: 16, color: Color(0xFF111827)),
            decoration: const InputDecoration(
              labelText: 'Staff Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            style: const TextStyle(fontSize: 16, color: Color(0xFF111827)),
            decoration: const InputDecoration(
              labelText: 'Password',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 52),
              ),
              onPressed: _submitEmail,
              child: const Text(
                'Sign In',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFC62828)),
            ),
            child: Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFB91C1C),
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickRolesPane(POSStore store) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Select Staff Member',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tap your name, then enter your 4-digit PIN:',
          style: TextStyle(fontSize: 14, color: Color(0xFF374151)),
        ),
        const SizedBox(height: 14),
        ...store.staffAccounts.map(
          (staff) {
            final isSel = _selectedStaff?.id == staff.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSel
                      ? const Color(0xFFFFC107)
                      : const Color(0xFFF8FAFC),
                  foregroundColor: const Color(0xFF111827),
                  side: BorderSide(
                    color: isSel
                        ? const Color(0xFFB45309)
                        : const Color(0xFFCBD5E1),
                    width: isSel ? 2 : 1.5,
                  ),
                  elevation: isSel ? 2 : 0,
                  minimumSize: const Size(double.infinity, 44),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: Icon(
                  Icons.person,
                  size: 20,
                  color: isSel
                      ? const Color(0xFF111827)
                      : const Color(0xFFC62828),
                ),
                label: Text(
                  '${staff.role.label} • ${staff.name}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _useEmailMode = false;
                    _selectedStaff = staff;
                    _pinController.clear();
                    _error = null;
                  });
                },
              ),
            );
          },
        ),
      ],
    );
  }
}
