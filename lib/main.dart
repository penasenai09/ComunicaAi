import 'dart:math';
import 'dart:typed_data';


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';


void main() {
  runApp(const ComunicaAiApp());
}

// ============================================================
// MODELO DE POSTO CADASTRADO PELO USUÁRIO
// ============================================================

class PostoCadastrado {
  final String nome;
  final String endereco;
  final String cidade;
  final String combustivel;
  final String preco;
  final Uint8List? foto;

  // Enquanto não existe geolocalização real nem avaliações de verdade,
  // estes dois campos simulam a distância até o posto (usada nos
  // filtros e na aba Rota) e a nota média do posto.
  final double distanciaKm;
  final double avaliacao;

  PostoCadastrado({
    required this.nome,
    required this.endereco,
    this.cidade = 'São José dos Campos',
    required this.combustivel,
    required this.preco,
    this.foto,
    this.distanciaKm = 5,
    this.avaliacao = 4.5,
  });

  // Converte o preço de texto ("R$ 4,79") para número, usado para
  // ordenar e para calcular a economia estimada.
  double get precoNumerico {
    final limpo = preco
        .replaceAll('R\$', '')
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(limpo) ?? 0;
  }
}

// Lista global (em memória) dos postos exibidos no app.
// Quando você tiver um backend, troque isso por dados vindos da API,
// já trazendo distância real (geolocalização) e avaliação real.
final ValueNotifier<List<PostoCadastrado>> postosGlobais = ValueNotifier(
  [
    PostoCadastrado(
      nome: 'Posto Avenida',
      endereco: 'Av. Principal, 123',
      cidade: 'São José dos Campos',
      combustivel: 'Gasolina',
      preco: 'R\$ 4,79',
      distanciaKm: 1.2,
      avaliacao: 4.6,
    ),
    PostoCadastrado(
      nome: 'Posto Econômico',
      endereco: 'Rua das Flores, 45',
      cidade: 'Jacareí',
      combustivel: 'Gasolina',
      preco: 'R\$ 4,72',
      distanciaKm: 1.4,
      avaliacao: 4.8,
    ),
    PostoCadastrado(
      nome: 'Shell Select',
      endereco: 'Rodovia dos Tamoios, km 12',
      cidade: 'Caçapava',
      combustivel: 'Gasolina',
      preco: 'R\$ 4,99',
      distanciaKm: 1.7,
      avaliacao: 4.4,
    ),
    PostoCadastrado(
      nome: 'Posto Ipiranga',
      endereco: 'Av. Central, 900',
      cidade: 'Taubaté',
      combustivel: 'Gasolina',
      preco: 'R\$ 4,89',
      distanciaKm: 2.1,
      avaliacao: 4.3,
    ),
  ],
);

// ============================================================
// PREFERÊNCIAS DE BUSCA (usadas na aba Rota)
// ============================================================

class PreferenciasBusca {
  final String combustivel;
  final double distanciaMaxima;
  final String ordenarPor;

  const PreferenciasBusca({
    this.combustivel = 'Gasolina',
    this.distanciaMaxima = 5,
    this.ordenarPor = 'Menor preço',
  });

  PreferenciasBusca copyWith({
    String? combustivel,
    double? distanciaMaxima,
    String? ordenarPor,
  }) {
    return PreferenciasBusca(
      combustivel: combustivel ?? this.combustivel,
      distanciaMaxima: distanciaMaxima ?? this.distanciaMaxima,
      ordenarPor: ordenarPor ?? this.ordenarPor,
    );
  }
}

// Preferências globais: alteradas pelos chips da aba Rota, que
// filtram e ordenam os postos automaticamente.
final ValueNotifier<PreferenciasBusca> preferenciasGlobais = ValueNotifier(
  const PreferenciasBusca(),
);

// ------------------------------------------------------------
// Seletores reutilizáveis (usados na Rota)
// ------------------------------------------------------------

Future<String?> selecionarCombustivel(
  BuildContext context,
  String atual,
) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Escolha o combustível',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            for (final opcao in ['Gasolina', 'Etanol', 'Diesel'])
              RadioListTile<String>(
                value: opcao,
                groupValue: atual,
                activeColor: roxo,
                title: Text(opcao),
                onChanged: (valor) => Navigator.pop(context, valor),
              ),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

Future<double?> selecionarDistancia(
  BuildContext context,
  double atual,
) {
  const opcoes = [1.0, 3.0, 5.0, 10.0, 20.0];

  return showModalBottomSheet<double>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Distância máxima dos postos',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            for (final distancia in opcoes)
              RadioListTile<double>(
                value: distancia,
                groupValue: atual,
                activeColor: roxo,
                title: Text(
                  distancia == 1 ? '1 km' : '${distancia.toInt()} km',
                ),
                onChanged: (valor) => Navigator.pop(context, valor),
              ),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

Future<String?> selecionarOrdenacao(
  BuildContext context,
  String atual,
) {
  const opcoes = [
    'Menor preço',
    'Menor distância',
    'Melhor avaliação',
  ];

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Como ordenar os postos?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            for (final opcao in opcoes)
              RadioListTile<String>(
                value: opcao,
                groupValue: atual,
                activeColor: roxo,
                title: Text(opcao),
                onChanged: (valor) => Navigator.pop(context, valor),
              ),
            const SizedBox(height: 10),
          ],
        ),
      );
    },
  );
}

// Aplica as preferências (combustível + distância máxima) e devolve
// a lista já filtrada e ordenada, pronta para ser exibida na Rota
// ou em qualquer outra tela que precise dos mesmos filtros.
List<PostoCadastrado> aplicarPreferencias(
  List<PostoCadastrado> postos,
  PreferenciasBusca preferencias,
) {
  final filtrados = postos
      .where((p) => p.combustivel == preferencias.combustivel)
      .where((p) => p.distanciaKm <= preferencias.distanciaMaxima)
      .toList();

  switch (preferencias.ordenarPor) {
    case 'Menor distância':
      filtrados.sort((a, b) => a.distanciaKm.compareTo(b.distanciaKm));
      break;
    case 'Melhor avaliação':
      filtrados.sort((a, b) => b.avaliacao.compareTo(a.avaliacao));
      break;
    case 'Menor preço':
    default:
      filtrados.sort(
        (a, b) => a.precoNumerico.compareTo(b.precoNumerico),
      );
  }

  return filtrados;
}

// ============================================================
// CORES DO COMUNICAi
// ============================================================

const Color roxo = Color(0xFF68458F);
const Color roxoEscuro = Color(0xFF392552);
const Color roxoClaro = Color(0xFFF1ECF7);
const Color fundo = Color(0xFFF8F7FA);
const Color texto = Color(0xFF1D2939);

// ============================================================
// APLICAÇÃO
// ============================================================

class ComunicaAiApp extends StatelessWidget {
  const ComunicaAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'comunicaAi',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: fundo,
        colorScheme: ColorScheme.fromSeed(
          seedColor: roxo,
          primary: roxo,
        ),
        fontFamily: 'Arial',
      ),
      home: const SplashPage(),
    );
  }
}

// ============================================================
// SPLASH SCREEN ANIMADA
// ============================================================

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<double> _textSlide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    // O logo começa menor e cresce suavemente.
    _logoScale = Tween<double>(
      begin: 0.55,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.65,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    // O logo aparece gradualmente.
    _logoOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.45,
          curve: Curves.easeIn,
        ),
      ),
    );

    // Nome e frase aparecem depois do logo.
    _textOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.55,
          0.85,
          curve: Curves.easeIn,
        ),
      ),
    );

    _textSlide = Tween<double>(
      begin: 20.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.55,
          0.90,
          curve: Curves.easeOut,
        ),
      ),
    );

    _controller.forward();

    // Depois da splash, entra na tela de cadastro.
    Future.delayed(const Duration(milliseconds: 3000), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const CadastroPage(),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: roxo,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // LOGO ANIMADO
                Opacity(
                  opacity: _logoOpacity.value,
                  child: Transform.scale(
                    scale: _logoScale.value,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.20),
                            blurRadius: 30,
                            spreadRadius: 2,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Image.asset(
                        'assets/logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // NOME DO APLICATIVO
                Opacity(
                  opacity: _textOpacity.value,
                  child: Transform.translate(
                    offset: Offset(0, _textSlide.value),
                    child: const Text(
                      'comunicaAi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // FRASE
                Opacity(
                  opacity: _textOpacity.value,
                  child: const Text(
                    'Encontre o melhor combustível perto de você',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                // INDICADOR DE CARREGAMENTO
                Opacity(
                  opacity: _textOpacity.value,
                  child: const SizedBox(
                    width: 25,
                    height: 25,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// CADASTRO
// ============================================================

class CadastroPage extends StatefulWidget {
  const CadastroPage({super.key});

  @override
  State<CadastroPage> createState() => _CadastroPageState();
}

class _CadastroPageState extends State<CadastroPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _cpfController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();
  final TextEditingController _confirmarSenhaController = TextEditingController();

  bool _mostrarSenha = false;
  bool _mostrarConfirmarSenha = false;
  bool _aceitouTermos = false;
  bool _enviando = false;

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _cpfController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  String? _validarNome(String? valor) {
    final nome = (valor ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    final partes = nome.split(' ').where((p) => p.isNotEmpty).toList();

    if (nome.isEmpty) return 'Informe seu nome completo';
    if (partes.length < 2) return 'Digite nome e sobrenome';
    if (partes.any((parte) => parte.length < 2)) {
      return 'Digite seu nome completo corretamente';
    }
    return null;
  }

  String? _validarEmail(String? valor) {
    final email = (valor ?? '').trim();
    final regex = RegExp(r'^[\w.\-+]+@[\w\-]+(?:\.[\w\-]+)+$');
    if (email.isEmpty) return 'Informe seu e-mail';
    if (!regex.hasMatch(email)) return 'Digite um e-mail válido';
    return null;
  }

  String? _validarTelefone(String? valor) {
    final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return 'Informe seu telefone';
    if (digitos.length != 10 && digitos.length != 11) {
      return 'Telefone inválido';
    }
    return null;
  }

  String? _validarCpf(String? valor) {
    final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return 'Informe seu CPF';
    if (digitos.length != 11) return 'CPF inválido';
    if (RegExp(r'^(\d)\1{10}$').hasMatch(digitos)) return 'CPF inválido';

    int soma = 0;
    for (int i = 0; i < 9; i++) {
      soma += int.parse(digitos[i]) * (10 - i);
    }
    int resto = (soma * 10) % 11;
    if (resto == 10) resto = 0;
    if (resto != int.parse(digitos[9])) return 'CPF inválido';

    soma = 0;
    for (int i = 0; i < 10; i++) {
      soma += int.parse(digitos[i]) * (11 - i);
    }
    resto = (soma * 10) % 11;
    if (resto == 10) resto = 0;
    if (resto != int.parse(digitos[10])) return 'CPF inválido';

    return null;
  }

  String? _validarSenha(String? valor) {
    final senha = valor ?? '';
    if (senha.isEmpty) return 'Crie uma senha';
    if (senha.length < 8) return 'A senha deve ter pelo menos 8 caracteres';
    if (!RegExp(r'[A-Za-z]').hasMatch(senha) ||
        !RegExp(r'\d').hasMatch(senha)) {
      return 'Use pelo menos 1 letra e 1 número';
    }
    return null;
  }

  String? _validarConfirmacao(String? valor) {
    if ((valor ?? '').isEmpty) return 'Confirme sua senha';
    if (valor != _senhaController.text) return 'As senhas não coincidem';
    return null;
  }

  Future<void> _cadastrar() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_aceitouTermos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aceite os termos de uso para continuar.'),
        ),
      );
      return;
    }

    setState(() => _enviando = true);

    // SIMULAÇÃO:
    // futuramente, envie estes dados para seu backend:
    // nome, email, telefone, cpf e senha.
    // O backend deverá criar a conta e enviar o código real por e-mail.
    await Future.delayed(const Duration(milliseconds: 900));

    if (!mounted) return;
    setState(() => _enviando = false);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VerificarEmailPage(
          email: _emailController.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundo,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on, color: roxo, size: 34),
                      const SizedBox(width: 6),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: texto,
                          ),
                          children: [
                            TextSpan(text: 'comunica'),
                            TextSpan(
                              text: 'Ai',
                              style: TextStyle(color: roxo),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'Crie sua conta para continuar',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 28),

                const Text('Nome completo', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _nomeController,
                  hint: 'Ex.: Otávio José Nascimento Pena',
                  icone: Icons.person_outline,
                  validator: _validarNome,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                ),

                const SizedBox(height: 18),
                const Text('E-mail', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _emailController,
                  hint: 'seuemail@exemplo.com',
                  icone: Icons.email_outlined,
                  validator: _validarEmail,
                  keyboardType: TextInputType.emailAddress,
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Você receberá um código para confirmar seu e-mail.',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),

                const SizedBox(height: 18),
                const Text('Telefone', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _telefoneController,
                  hint: '(00) 00000-0000',
                  icone: Icons.phone_outlined,
                  validator: _validarTelefone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                ),

                const SizedBox(height: 18),
                const Text('CPF', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _cpfController,
                  hint: '000.000.000-00',
                  icone: Icons.badge_outlined,
                  validator: _validarCpf,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                ),

                const SizedBox(height: 18),
                const Text('Senha', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _senhaController,
                  hint: 'Mínimo 8 caracteres',
                  icone: Icons.lock_outline,
                  validator: _validarSenha,
                  obscureText: !_mostrarSenha,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _mostrarSenha ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                    ),
                    onPressed: () => setState(() => _mostrarSenha = !_mostrarSenha),
                  ),
                  onChanged: (_) {
                    if (_confirmarSenhaController.text.isNotEmpty) {
                      setState(() {});
                    }
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Use pelo menos 8 caracteres, com letras e números.',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),

                const SizedBox(height: 18),
                const Text('Confirmar senha', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _confirmarSenhaController,
                  hint: 'Digite a senha novamente',
                  icone: Icons.lock_reset_outlined,
                  validator: _validarConfirmacao,
                  obscureText: !_mostrarConfirmarSenha,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _mostrarConfirmarSenha ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                    ),
                    onPressed: () => setState(
                      () => _mostrarConfirmarSenha = !_mostrarConfirmarSenha,
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _aceitouTermos,
                      activeColor: roxo,
                      onChanged: (valor) {
                        setState(() => _aceitouTermos = valor ?? false);
                      },
                    ),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Li e aceito os termos de uso e a política de privacidade.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: roxo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    onPressed: _enviando ? null : _cadastrar,
                    child: _enviando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Criar conta',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),

                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Seu e-mail será verificado antes de entrar no aplicativo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campoTexto({
    required TextEditingController controller,
    required String hint,
    required IconData icone,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    bool obscureText = false,
    Widget? suffixIcon,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        inputFormatters: inputFormatters,
        validator: validator,
        obscureText: obscureText,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon: Icon(icone, color: roxo),
          suffixIcon: suffixIcon,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// VERIFICAÇÃO DE E-MAIL
// ============================================================

class VerificarEmailPage extends StatefulWidget {
  final String email;

  const VerificarEmailPage({super.key, required this.email});

  @override
  State<VerificarEmailPage> createState() => _VerificarEmailPageState();
}

class _VerificarEmailPageState extends State<VerificarEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _codigoController = TextEditingController();

  // Código apenas para demonstração enquanto o backend ainda não existe.
  static const String _codigoDemonstracao = '123456';
  bool _verificando = false;

  @override
  void dispose() {
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _verificar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _verificando = true);
    await Future.delayed(const Duration(milliseconds: 700));

    if (!mounted) return;

    if (_codigoController.text.trim() == _codigoDemonstracao) {
      setState(() => _verificando = false);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } else {
      setState(() => _verificando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Código incorreto. Confira o código recebido.'),
        ),
      );
    }
  }

  void _reenviarCodigo() {
    // SIMULAÇÃO: futuramente este botão chamará o endpoint do backend
    // responsável por enviar um novo código para o e-mail.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Novo código enviado! Código de demonstração: 123456'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundo,
      appBar: AppBar(
        backgroundColor: fundo,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: texto),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: const BoxDecoration(
                    color: roxoClaro,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_read_outlined,
                    color: roxo,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Verifique seu e-mail',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Enviamos um código de 6 dígitos para:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: roxo,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 35),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: TextFormField(
                    controller: _codigoController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (valor) {
                      if ((valor ?? '').length != 6) {
                        return 'Digite os 6 dígitos do código';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: '000000',
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: roxo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    onPressed: _verificando ? null : _verificar,
                    child: _verificando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Verificar e continuar',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: _reenviarCodigo,
                  child: const Text(
                    'Não recebeu? Reenviar código',
                    style: TextStyle(color: roxo, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: roxoClaro,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: roxo),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Modo demonstração: enquanto o backend não estiver conectado, use o código 123456 para testar a verificação.',
                          style: TextStyle(fontSize: 12, color: texto),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CADASTRAR POSTO (COM FOTO + IA)
// ============================================================

class CadastrarPostoPage extends StatefulWidget {
  const CadastrarPostoPage({super.key});

  @override
  State<CadastrarPostoPage> createState() => _CadastrarPostoPageState();
}

class _CadastrarPostoPageState extends State<CadastrarPostoPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _enderecoController = TextEditingController();
  final TextEditingController _precoController = TextEditingController();

  String _combustivelSelecionado = 'Gasolina';
  String _cidadeSelecionada = 'São José dos Campos';
  final List<String> _combustiveis = ['Gasolina', 'Etanol', 'Diesel'];
  final List<String> _cidadesDisponiveis = [
    'Caçapava',
    'Igaratá',
    'Jacareí',
    'Jambeiro',
    'Paraibuna',
    'Santa Branca',
    'São José dos Campos',
  ];

  Uint8List? _bytesImagem;
  bool _analisando = false;
  bool _enviando = false;

  @override
  void dispose() {
    _nomeController.dispose();
    _enderecoController.dispose();
    _precoController.dispose();
    super.dispose();
  }

  Future<void> _selecionarImagem(ImageSource origem) async {
    final picker = ImagePicker();

    final XFile? arquivo = await picker.pickImage(
      source: origem,
      imageQuality: 80,
    );

    if (arquivo == null) return;

    final bytes = await arquivo.readAsBytes();

    setState(() {
      _bytesImagem = bytes;
    });

    _analisarComIA();
  }

  Future<void> _analisarComIA() async {
    setState(() {
      _analisando = true;
    });

    // ------------------------------------------------------------
    // INTEGRAÇÃO COM A IA (a fazer):
    // Envie `_bytesImagem` para o endpoint da sua API de reconhecimento
    // (ex: via http.post ou dio, como multipart/form-data) e use a
    // resposta para preencher os campos abaixo automaticamente.
    //
    // Exemplo do que a chamada real poderia parecer:
    //
    // final resposta = await suaApi.reconhecerPlacaDePreco(_bytesImagem!);
    // _precoController.text = resposta.preco;
    // _combustivelSelecionado = resposta.combustivel;
    // ------------------------------------------------------------

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    setState(() {
      _analisando = false;
      _precoController.text = '4,89';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'A IA identificou um valor na foto. Confira antes de enviar.',
        ),
      ),
    );
  }

  void _cadastrarPosto() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_bytesImagem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tire ou escolha uma foto da placa de preços'),
        ),
      );
      return;
    }

    setState(() {
      _enviando = true;
    });

    // Aqui é o lugar para enviar os dados (+ foto) para o seu backend
    // e persistir de verdade o posto cadastrado.
    await Future.delayed(const Duration(milliseconds: 700));

    // SIMULAÇÃO: sem geolocalização real ainda, geramos uma distância
    // e avaliação de exemplo. Troque isso pela distância calculada a
    // partir da localização do usuário e pelas avaliações reais.
    final aleatorio = Random();
    final distanciaSimulada =
        double.parse((1 + aleatorio.nextDouble() * 14).toStringAsFixed(1));
    final avaliacaoSimulada =
        double.parse((3.8 + aleatorio.nextDouble() * 1.2).toStringAsFixed(1));

    final novoPosto = PostoCadastrado(
      nome: _nomeController.text.trim(),
      endereco: _enderecoController.text.trim(),
      cidade: _cidadeSelecionada,
      combustivel: _combustivelSelecionado,
      preco: 'R\$ ${_precoController.text.trim()}',
      foto: _bytesImagem,
      distanciaKm: distanciaSimulada,
      avaliacao: avaliacaoSimulada,
    );

    postosGlobais.value = [...postosGlobais.value, novoPosto];

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundo,
      appBar: AppBar(
        backgroundColor: fundo,
        elevation: 0,
        foregroundColor: texto,
        title: const Text(
          'Cadastrar posto',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const Text(
                  'Foto da placa de preços',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                GestureDetector(
                  onTap: _analisando
                      ? null
                      : () => _selecionarImagem(ImageSource.camera),
                  child: Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _bytesImagem == null
                        ? const Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                size: 40,
                                color: roxo,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Toque para tirar uma foto',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _bytesImagem!,
                                fit: BoxFit.cover,
                              ),
                              if (_analisando)
                                Container(
                                  color: Colors.black.withOpacity(.45),
                                  child: const Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                        SizedBox(height: 10),
                                        Text(
                                          'Analisando com a IA...',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _analisando
                          ? null
                          : () => _selecionarImagem(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt, color: roxo),
                      label: const Text(
                        'Câmera',
                        style: TextStyle(color: roxo),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _analisando
                          ? null
                          : () => _selecionarImagem(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library, color: roxo),
                      label: const Text(
                        'Galeria',
                        style: TextStyle(color: roxo),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                const Text(
                  'Nome do posto',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _nomeController,
                  hint: 'Ex: Posto Avenida',
                  icone: Icons.local_gas_station_outlined,
                  validator: (v) =>
                      (v == null || v.trim().length < 3)
                          ? 'Informe o nome do posto'
                          : null,
                ),

                const SizedBox(height: 20),

                const Text(
                  'Endereço',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _enderecoController,
                  hint: 'Rua, número, bairro',
                  icone: Icons.location_on_outlined,
                  validator: (v) =>
                      (v == null || v.trim().length < 5)
                          ? 'Informe o endereço'
                          : null,
                ),

                const SizedBox(height: 20),

                const Text(
                  'Cidade',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _cidadeSelecionada,
                      isExpanded: true,
                      icon: const Icon(Icons.expand_more, color: roxo),
                      items: _cidadesDisponiveis
                          .map((cidade) => DropdownMenuItem<String>(
                                value: cidade,
                                child: Text(cidade),
                              ))
                          .toList(),
                      onChanged: (valor) {
                        if (valor == null) return;
                        setState(() => _cidadeSelecionada = valor);
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Combustível',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _combustivelSelecionado,
                      isExpanded: true,
                      icon: const Icon(Icons.expand_more, color: roxo),
                      items: _combustiveis
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c),
                            ),
                          )
                          .toList(),
                      onChanged: (valor) {
                        if (valor == null) return;
                        setState(() {
                          _combustivelSelecionado = valor;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Preço (identificado pela IA)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _campoTexto(
                  controller: _precoController,
                  hint: '0,00',
                  icone: Icons.attach_money,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty)
                          ? 'Preço não identificado, tire outra foto ou digite manualmente'
                          : null,
                ),

                const SizedBox(height: 35),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: roxo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    onPressed: _enviando ? null : _cadastrarPosto,
                    child: _enviando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Cadastrar posto',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campoTexto({
    required TextEditingController controller,
    required String hint,
    required IconData icone,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon: Icon(icone, color: roxo),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HOME / NAVEGAÇÃO
// ============================================================

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int paginaAtual = 0;

  final List<Widget> paginas = const [
    MapaPage(),
    RotaPage(),
    PostosPage(),
    FavoritosPage(),
    PerfilPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: paginas[paginaAtual],

      bottomNavigationBar: NavigationBar(
        selectedIndex: paginaAtual,

        backgroundColor: Colors.white,

        indicatorColor: roxoClaro,

        onDestinationSelected: (index) {
          setState(() {
            paginaAtual = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on),
            label: 'Mapa',
          ),

          NavigationDestination(
            icon: Icon(Icons.alt_route_outlined),
            selectedIcon: Icon(Icons.alt_route),
            label: 'Rota',
          ),

          NavigationDestination(
            icon: Icon(Icons.local_gas_station_outlined),
            selectedIcon: Icon(Icons.local_gas_station),
            label: 'Postos',
          ),

          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favoritos',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MAPA
// ============================================================

class MapaPage extends StatefulWidget {
  const MapaPage({super.key});

  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> {
  final TextEditingController _pesquisaController = TextEditingController();
  String _pesquisa = '';
  String _ordenarPor = 'Proximidade';
  String? _cidadeSelecionada;

  // Guarda o quanto o painel "Postos próximos" está aberto (usado para
  // esconder o botão fixo quando o painel é arrastado para baixo).
  final ValueNotifier<double> _extentSheet = ValueNotifier(0.43);

  static const List<String> _cidades = [
    'Caçapava',
    'Igaratá',
    'Jacareí',
    'Jambeiro',
    'Paraibuna',
    'Santa Branca',
    'São José dos Campos',
  ];

  @override
  void dispose() {
    _pesquisaController.dispose();
    _extentSheet.dispose();
    super.dispose();
  }

  List<PostoCadastrado> _filtrarPostos(List<PostoCadastrado> postos) {
    final termo = _pesquisa.trim().toLowerCase();
    final filtrados = postos.where((posto) {
      final correspondePesquisa = termo.isEmpty ||
          posto.nome.toString().toLowerCase().contains(termo) ||
          posto.combustivel.toString().toLowerCase().contains(termo) ||
          posto.cidade.toString().toLowerCase().contains(termo) ||
          posto.endereco.toString().toLowerCase().contains(termo);
      final correspondeCidade = _cidadeSelecionada == null ||
          posto.cidade.toString() == _cidadeSelecionada;
      return correspondePesquisa && correspondeCidade;
    }).toList();

    if (_ordenarPor == 'Menor preço') {
      filtrados.sort((a, b) => a.precoNumerico.compareTo(b.precoNumerico));
    } else {
      filtrados.sort((a, b) => a.distanciaKm.compareTo(b.distanciaKm));
    }
    return filtrados;
  }

  Future<void> _abrirFiltros() async {
    // Ao abrir, as opções começam desmarcadas. A seleção temporária só
    // passa a valer depois que a pessoa tocar em uma opção e confirmar.
    String? ordenacaoTemporaria;
    String? cidadeTemporaria;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, atualizarSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Filtros de pesquisa',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 18),
                    const Text('Ordenar por',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final opcao in ['Proximidade', 'Menor preço'])
                          ChoiceChip(
                            label: Text(opcao),
                            selected: ordenacaoTemporaria == opcao,
                            selectedColor: roxoClaro,
                            labelStyle: TextStyle(
                              color: ordenacaoTemporaria == opcao ? roxo : texto,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (selecionado) => atualizarSheet(() {
                              // Tocar novamente na opção selecionada desmarca.
                              ordenacaoTemporaria = selecionado ? opcao : null;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Cidade',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: cidadeTemporaria,
                      isExpanded: true,
                      hint: const Text('Selecione uma cidade'),
                      decoration: InputDecoration(
                        hintText: 'Selecione uma cidade',
                        filled: true,
                        fillColor: fundo,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: [
                        ..._cidades.map((cidade) => DropdownMenuItem<String>(
                              value: cidade,
                              child: Text(cidade),
                            )),
                      ],
                      onChanged: (valor) => atualizarSheet(() {
                        cidadeTemporaria = valor;
                      }),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              atualizarSheet(() {
                                ordenacaoTemporaria = null;
                                cidadeTemporaria = null;
                              });
                            },
                            child: const Text('Limpar filtros'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: roxo,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              setState(() {
                                // Sem ordenação escolhida, mantém o padrão de proximidade.
                                _ordenarPor = ordenacaoTemporaria ?? 'Proximidade';
                                _cidadeSelecionada = cidadeTemporaria;
                              });
                              Navigator.pop(sheetContext);
                            },
                            child: const Text('Aplicar filtros'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(color: Color(0xFFEDEBF0)),
            child: CustomPaint(
              painter: MapaPainter(),
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            top: 15,
            left: 18,
            right: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(.08), blurRadius: 10),
                    ],
                  ),
                  child: const Icon(Icons.menu, color: texto),
                ),
                Row(
                  children: [
                    const Icon(Icons.location_on, color: roxo, size: 28),
                    const SizedBox(width: 5),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: texto,
                        ),
                        children: [
                          TextSpan(text: 'comunica'),
                          TextSpan(text: 'Ai', style: TextStyle(color: roxo)),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.notifications_none),
                ),
              ],
            ),
          ),
          Positioned(
            top: 78,
            left: 18,
            right: 18,
            child: Container(
              height: 58,
              padding: const EdgeInsets.only(left: 16, right: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(.08), blurRadius: 15),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: Colors.grey),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _pesquisaController,
                      onChanged: (valor) => setState(() => _pesquisa = valor),
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        hintText: 'Buscar posto, combustível ou cidade',
                        hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_pesquisa.isNotEmpty)
                    IconButton(
                      tooltip: 'Limpar pesquisa',
                      onPressed: () {
                        _pesquisaController.clear();
                        setState(() => _pesquisa = '');
                      },
                      icon: const Icon(Icons.close, color: Colors.grey),
                    ),
                  IconButton(
                    tooltip: 'Filtros',
                    onPressed: _abrirFiltros,
                    icon: const Icon(Icons.tune, color: roxo),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 235,
            left: 40,
            child: PrecoPin(preco: 'R\$ 4,89', distancia: '2,1 km'),
          ),
          const Positioned(
            top: 320,
            right: 35,
            child: PrecoPin(preco: 'R\$ 5,19', distancia: '3,4 km'),
          ),
          const Positioned(
            top: 470,
            left: 30,
            child: PrecoPin(preco: 'R\$ 4,99', distancia: '1,7 km'),
          ),
          const Positioned(
            top: 455,
            right: 30,
            child: PrecoPin(
              preco: 'R\$ 4,79',
              distancia: '1,2 km',
              destaque: true,
            ),
          ),
          Positioned(
            top: 390,
            left: MediaQuery.of(context).size.width / 2 - 25,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: roxo,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 5),
              ),
              child: const Icon(Icons.navigation, color: Colors.white),
            ),
          ),

          // ======================================================
          // PAINEL "POSTOS PRÓXIMOS" (ARRASTÁVEL)
          // Arraste para baixo para ver mais o mapa e para cima para
          // voltar ao tamanho normal (ou expandir quase em tela cheia).
          // ======================================================
          Positioned.fill(
            child: NotificationListener<DraggableScrollableNotification>(
              onNotification: (notificacao) {
                _extentSheet.value = notificacao.extent;
                return false;
              },
              child: DraggableScrollableSheet(
                initialChildSize: 0.43, // tamanho normal (igual ao de antes)
                minChildSize: 0.14, // quase todo o mapa visível
                maxChildSize: 0.85, // painel quase em tela cheia
                snap: true,
                snapSizes: const [0.14, 0.43, 0.85],
                builder: (context, scrollController) {
                  return Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.10),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        ValueListenableBuilder<List<PostoCadastrado>>(
                          valueListenable: postosGlobais,
                          builder: (context, postos, _) {
                            final resultados = _filtrarPostos(postos);

                            return CustomScrollView(
                              controller: scrollController,
                              slivers: [
                                // CABEÇALHO (alça + título)
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 12, 16, 6),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Center(
                                          child: Container(
                                            width: 45,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade300,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _cidadeSelecionada == null
                                                    ? 'Postos próximos'
                                                    : 'Postos em $_cidadeSelecionada',
                                                style: const TextStyle(
                                                  fontSize: 19,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              '${resultados.length} encontrados',
                                              style: const TextStyle(
                                                color: roxo,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (_ordenarPor != 'Proximidade' ||
                                            _cidadeSelecionada != null)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Ordenação: $_ordenarPor'
                                              '${_cidadeSelecionada == null ? '' : ' • $_cidadeSelecionada'}',
                                              style: const TextStyle(
                                                color: Colors.grey,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),

                                // LISTA DE POSTOS
                                if (resultados.isEmpty)
                                  const SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.all(30),
                                      child: Text(
                                        'Nenhum posto encontrado. Tente outra busca ou limpe os filtros.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ),
                                  )
                                else
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    sliver: SliverList(
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final posto = resultados[index];
                                          return Column(
                                            children: [
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 7),
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      width: 42,
                                                      height: 42,
                                                      decoration: BoxDecoration(
                                                        color: roxoClaro,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12),
                                                      ),
                                                      child: const Icon(
                                                        Icons.local_gas_station,
                                                        color: roxo,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            posto.nome
                                                                .toString(),
                                                            style:
                                                                const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontSize: 13,
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          Text(
                                                            '${posto.distanciaKm.toStringAsFixed(1).replaceAll('.', ',')} km • ${posto.combustivel.toString()} • ${posto.cidade.toString()}',
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.grey,
                                                              fontSize: 10,
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      posto.preco.toString(),
                                                      style: const TextStyle(
                                                        color: roxo,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (index < resultados.length - 1)
                                                const Divider(
                                                  height: 1,
                                                  color: Color(0xFFF0EDF3),
                                                ),
                                            ],
                                          );
                                        },
                                        childCount: resultados.length,
                                      ),
                                    ),
                                  ),

                                // Espaço para o botão fixo não cobrir o último item
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 80),
                                ),
                              ],
                            );
                          },
                        ),

                        // BOTÃO FIXO NO RODAPÉ DO PAINEL
                        // (some quando o painel está recolhido)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: ValueListenableBuilder<double>(
                            valueListenable: _extentSheet,
                            builder: (context, extent, _) {
                              if (extent < 0.3) return const SizedBox.shrink();
                              return Container(
                                color: Colors.white,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 14),
                                child: SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: roxo,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                    onPressed: _abrirFiltros,
                                    child: const Text(
                                      'Encontrar o mais barato na minha rota',
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ROTA
// ============================================================

class RotaPage extends StatelessWidget {
  const RotaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: fundo,

        body: ValueListenableBuilder<PreferenciasBusca>(
          valueListenable: preferenciasGlobais,
          builder: (context, preferencias, _) {
            return ValueListenableBuilder<List<PostoCadastrado>>(
              valueListenable: postosGlobais,
              builder: (context, todosPostos, _) {
                final postosFiltrados = aplicarPreferencias(
                  todosPostos,
                  preferencias,
                );

                final melhorOpcao = postosFiltrados.isNotEmpty
                    ? postosFiltrados.first
                    : null;

                double economiaEstimada = 0;
                if (postosFiltrados.length > 1) {
                  final precos =
                      postosFiltrados.map((p) => p.precoNumerico).toList();
                  economiaEstimada =
                      precos.reduce(max) - precos.reduce(min);
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      const SizedBox(height: 10),

                      Row(
                        children: [

                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.arrow_back),
                          ),

                          const Expanded(
                            child: Center(
                              child: Text(
                                'Minha rota',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 48),
                        ],
                      ),

                      const SizedBox(height: 15),

                      // ORIGEM / DESTINO

                      Container(
                        padding: const EdgeInsets.all(18),

                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: const Column(
                          children: [

                            LinhaRota(
                              icone: Icons.radio_button_checked,
                              texto: 'São José dos Campos - SP',
                              cor: roxo,
                            ),

                            Divider(),

                            LinhaRota(
                              icone: Icons.location_on,
                              texto: 'São Paulo - SP',
                              cor: Colors.red,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // FILTROS DA BUSCA

                      const Text(
                        'Filtros da busca',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          _chipFiltro(
                            icone: Icons.local_gas_station,
                            rotulo: preferencias.combustivel,
                            onTap: () async {
                              final resultado =
                                  await selecionarCombustivel(
                                context,
                                preferencias.combustivel,
                              );
                              if (resultado != null) {
                                preferenciasGlobais.value =
                                    preferencias.copyWith(
                                  combustivel: resultado,
                                );
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          _chipFiltro(
                            icone: Icons.location_on_outlined,
                            rotulo:
                                'até ${preferencias.distanciaMaxima.toInt()} km',
                            onTap: () async {
                              final resultado =
                                  await selecionarDistancia(
                                context,
                                preferencias.distanciaMaxima,
                              );
                              if (resultado != null) {
                                preferenciasGlobais.value =
                                    preferencias.copyWith(
                                  distanciaMaxima: resultado,
                                );
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          _chipFiltro(
                            icone: Icons.swap_vert,
                            rotulo: preferencias.ordenarPor,
                            onTap: () async {
                              final resultado =
                                  await selecionarOrdenacao(
                                context,
                                preferencias.ordenarPor,
                              );
                              if (resultado != null) {
                                preferenciasGlobais.value =
                                    preferencias.copyWith(
                                  ordenarPor: resultado,
                                );
                              }
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 25),

                      const Text(
                        'Postos na sua rota',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 15),

                      if (postosFiltrados.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.search_off,
                                color: Colors.grey,
                                size: 32,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Nenhum posto de ${preferencias.combustivel} '
                                'em até ${preferencias.distanciaMaxima.toInt()} km.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: () async {
                                  final resultado =
                                      await selecionarDistancia(
                                    context,
                                    preferencias.distanciaMaxima,
                                  );
                                  if (resultado != null) {
                                    preferenciasGlobais.value =
                                        preferencias.copyWith(
                                      distanciaMaxima: resultado,
                                    );
                                  }
                                },
                                child: const Text(
                                  'Aumentar distância máxima',
                                  style: TextStyle(color: roxo),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        for (final posto in postosFiltrados.skip(1))
                          PostoRota(
                            nome: posto.nome,
                            preco: posto.preco,
                            distancia:
                                '${posto.distanciaKm.toStringAsFixed(1)} km da rota',
                          ),

                        if (melhorOpcao != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: roxoClaro,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: roxo),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.local_gas_station,
                                  color: roxo,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        melhorOpcao.nome,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        preferencias.ordenarPor ==
                                                'Menor distância'
                                            ? '⭐ MAIS PRÓXIMO'
                                            : preferencias.ordenarPor ==
                                                    'Melhor avaliação'
                                                ? '⭐ MELHOR AVALIADO'
                                                : '⭐ MELHOR PREÇO',
                                        style: const TextStyle(
                                          color: roxo,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${melhorOpcao.distanciaKm.toStringAsFixed(1)} km da rota',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  melhorOpcao.preco,
                                  style: const TextStyle(
                                    color: roxo,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 10),

                        // ECONOMIA

                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '💰 Melhor opção na sua rota',
                                style: TextStyle(
                                  color: roxo,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Economia estimada',
                                style: TextStyle(color: Colors.grey),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'R\$ ${economiaEstimada.toStringAsFixed(2).replaceAll('.', ',')}',
                                style: const TextStyle(
                                  color: roxo,
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _chipFiltro({
    required IconData icone,
    required String rotulo,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: roxoClaro),
          ),
          child: Column(
            children: [
              Icon(icone, color: roxo, size: 18),
              const SizedBox(height: 4),
              Text(
                rotulo,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: texto,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// POSTOS
// ============================================================

class PostosPage extends StatelessWidget {
  const PostosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: fundo,

        body: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              const SizedBox(height: 10),

              const Text(
                'Postos próximos',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              Container(
                height: 55,

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),

                child: const Row(
                  children: [

                    SizedBox(width: 15),

                    Icon(Icons.search),

                    SizedBox(width: 10),

                    Text(
                      'Buscar posto',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),

                    Spacer(),

                    Icon(
                      Icons.tune,
                      color: roxo,
                    ),

                    SizedBox(width: 15),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [

                  _categoria('Todos', true),

                  _categoria('Gasolina', false),

                  _categoria('Etanol', false),

                  _categoria('Diesel', false),
                ],
              ),

              const SizedBox(height: 15),

              Expanded(
                child: ValueListenableBuilder<List<PostoCadastrado>>(
                  valueListenable: postosGlobais,
                  builder: (context, postos, _) {
                    return ListView.builder(
                      itemCount: postos.length,
                      itemBuilder: (context, index) {
                        final posto = postos[index];
                        return PostoCompleto(
                          nome: posto.nome,
                          preco: posto.preco,
                          distancia: posto.endereco,
                          avaliacao: '—',
                          foto: posto.foto,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: roxo,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: const Text('Cadastrar posto'),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CadastrarPostoPage(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _categoria(String texto, bool ativo) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 5),

        padding: const EdgeInsets.symmetric(
          vertical: 10,
        ),

        decoration: BoxDecoration(
          color: ativo ? roxo : Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),

        child: Text(
          texto,
          textAlign: TextAlign.center,

          style: TextStyle(
            color: ativo ? Colors.white : const Color(0xFF1D2939),
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FAVORITOS
// ============================================================

class FavoritosPage extends StatelessWidget {
  const FavoritosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            const SizedBox(height: 15),

            const Text(
              'Favoritos',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Postos que você salvou',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),

            const PostoFavorito(
              nome: 'Posto Avenida',
              preco: 'R\$ 4,79',
              distancia: '1,2 km',
            ),

            const PostoFavorito(
              nome: 'Posto Econômico',
              preco: 'R\$ 4,72',
              distancia: '3,8 km',
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PERFIL
// ============================================================

class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  String nomeUsuario = 'Meu nome';
  String emailUsuario = 'meuemail@exemplo.com';
  String telefoneUsuario = '(00) 00000-0000';

  bool notificacoesAtivas = true;

  bool compartilharLocalizacao = true;
  bool permitirContribuicoes = true;

  Future<void> _editarDadosPessoais() async {
    final nomeController =
        TextEditingController(text: nomeUsuario);
    final emailController =
        TextEditingController(text: emailUsuario);
    final telefoneController =
        TextEditingController(text: telefoneUsuario);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Dados pessoais',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomeController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Nome completo',
                    prefixIcon: const Icon(
                      Icons.person_outline,
                      color: roxo,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      color: roxo,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: telefoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Telefone',
                    prefixIcon: const Icon(
                      Icons.phone_outlined,
                      color: roxo,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: roxo,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (nomeController.text.trim().isEmpty ||
                    emailController.text.trim().isEmpty ||
                    telefoneController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Preencha todos os dados.',
                      ),
                    ),
                  );
                  return;
                }

                setState(() {
                  nomeUsuario = nomeController.text.trim();
                  emailUsuario = emailController.text.trim();
                  telefoneUsuario =
                      telefoneController.text.trim();
                });

                Navigator.pop(dialogContext);
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    nomeController.dispose();
    emailController.dispose();
    telefoneController.dispose();
  }

  Future<void> _abrirPrivacidade() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Privacidade',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.location_on_outlined,
                        color: roxo,
                      ),
                      title: const Text(
                        'Compartilhar localização',
                      ),
                      subtitle: const Text(
                        'Permite usar sua localização para encontrar postos próximos.',
                      ),
                      value: compartilharLocalizacao,
                      activeColor: roxo,
                      onChanged: (valor) {
                        setSheetState(() {
                          compartilharLocalizacao = valor;
                        });
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.camera_alt_outlined,
                        color: roxo,
                      ),
                      title: const Text(
                        'Permitir contribuições',
                      ),
                      subtitle: const Text(
                        'Permite enviar fotos e informações de preços para o app.',
                      ),
                      value: permitirContribuicoes,
                      activeColor: roxo,
                      onChanged: (valor) {
                        setSheetState(() {
                          permitirContribuicoes = valor;
                        });
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _abrirAjuda() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ajuda e suporte',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const ExpansionTile(
                  leading: Icon(
                    Icons.help_outline,
                    color: roxo,
                  ),
                  title: Text('Como funciona o comunicaAi?'),
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        16,
                      ),
                      child: Text(
                        'O app ajuda motociclistas a encontrar postos próximos ou no caminho da rota e comparar preços de combustível.',
                      ),
                    ),
                  ],
                ),
                const ExpansionTile(
                  leading: Icon(
                    Icons.camera_alt_outlined,
                    color: roxo,
                  ),
                  title: Text('Como enviar uma foto?'),
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        16,
                      ),
                      child: Text(
                        'Entre em Postos, toque em Cadastrar posto e tire ou escolha uma foto da placa de preços. A IA poderá identificar as informações automaticamente.',
                      ),
                    ),
                  ],
                ),
                const ExpansionTile(
                  leading: Icon(
                    Icons.price_check_outlined,
                    color: roxo,
                  ),
                  title: Text('Posso corrigir um preço?'),
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        16,
                      ),
                      child: Text(
                        'Sim. Confira as informações identificadas pela IA antes de enviar e corrija os valores quando necessário.',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: roxo,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(this.context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Em breve: atendimento pelo suporte.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.support_agent),
                    label: const Text('Falar com suporte'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _abrirSobre() async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(
                Icons.location_on,
                color: roxo,
              ),
              const SizedBox(width: 8),
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: texto,
                  ),
                  children: [
                    TextSpan(text: 'comunica'),
                    TextSpan(
                      text: 'Ai',
                      style: TextStyle(color: roxo),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: const Text(
            'Versão 1.0.0\n\n'
            'O comunicaAi foi criado para ajudar motociclistas '
            'a encontrar postos e comparar preços de combustível, '
            'contando também com contribuições da comunidade e '
            'análise de imagens por IA.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Fechar',
                style: TextStyle(color: roxo),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sairDaConta() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Sair da conta?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Você precisará fazer o cadastro novamente para '
            'entrar no aplicativo enquanto o login real ainda '
            'não estiver conectado ao backend.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: roxo,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sair'),
            ),
          ],
        );
      },
    );

    if (confirmar != true || !mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const CadastroPage(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 15),

            // CABEÇALHO
            Row(
              children: [
                GestureDetector(
                  onTap: _editarDadosPessoais,
                  child: const CircleAvatar(
                    radius: 32,
                    backgroundColor: roxoClaro,
                    child: Icon(
                      Icons.person,
                      size: 35,
                      color: roxo,
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Olá, ${nomeUsuario.split(' ').first}! 👋',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Meu perfil',
                        style: TextStyle(color: roxo),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editarDadosPessoais,
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: roxo,
                  ),
                  tooltip: 'Editar perfil',
                ),
              ],
            ),

            const SizedBox(height: 25),

            // CONTA
            CardPerfil(
              titulo: 'Conta',
              children: [
                OpcaoPerfil(
                  icone: Icons.person_outline,
                  titulo: 'Dados pessoais',
                  valor: 'Editar',
                  onTap: _editarDadosPessoais,
                ),
                ListTile(
                  leading: const Icon(
                    Icons.notifications_none,
                    color: roxo,
                  ),
                  title: const Text('Notificações'),
                  subtitle: Text(
                    notificacoesAtivas
                        ? 'Receber avisos de preços e atualizações'
                        : 'Notificações desativadas',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Switch(
                    value: notificacoesAtivas,
                    activeColor: roxo,
                    onChanged: (valor) {
                      setState(() {
                        notificacoesAtivas = valor;
                      });
                    },
                  ),
                ),
                OpcaoPerfil(
                  icone: Icons.lock_outline,
                  titulo: 'Privacidade',
                  onTap: _abrirPrivacidade,
                ),
                OpcaoPerfil(
                  icone: Icons.help_outline,
                  titulo: 'Ajuda e suporte',
                  onTap: _abrirAjuda,
                ),
                OpcaoPerfil(
                  icone: Icons.info_outline,
                  titulo: 'Sobre o comunicaAi',
                  valor: 'v1.0.0',
                  onTap: _abrirSobre,
                ),
                ListTile(
                  onTap: _sairDaConta,
                  leading: const Icon(
                    Icons.logout,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Sair da conta',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // RESUMO DO PERFIL
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: roxoClaro,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.email_outlined,
                    color: roxo,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          emailUsuario,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          telefoneUsuario,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// COMPONENTES
// ============================================================

class PrecoPin extends StatelessWidget {
  final String preco;
  final String distancia;
  final bool destaque;

  const PrecoPin({
    super.key,
    required this.preco,
    required this.distancia,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.12),
            blurRadius: 12,
          ),
        ],
      ),

      child: Row(
        children: [

          Icon(
            Icons.local_gas_station,
            color: destaque ? roxo : Colors.grey,
            size: 22,
          ),

          const SizedBox(width: 7),

          Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Text(
                preco,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: destaque ? roxo : texto,
                ),
              ),

              Text(
                distancia,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================

class PostoMini extends StatelessWidget {
  final String nome;
  final String distancia;
  final String preco;

  const PostoMini({
    super.key,
    required this.nome,
    required this.distancia,
    required this.preco,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
      ),

      child: Row(
        children: [

          Container(
            width: 45,
            height: 45,

            decoration: BoxDecoration(
              color: roxoClaro,
              borderRadius: BorderRadius.circular(12),
            ),

            child: const Icon(
              Icons.local_gas_station,
              color: roxo,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  '$distancia • Gasolina comum',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          Text(
            preco,
            style: const TextStyle(
              color: roxo,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================

class LinhaRota extends StatelessWidget {
  final IconData icone;
  final String texto;
  final Color cor;

  const LinhaRota({
    super.key,
    required this.icone,
    required this.texto,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [

        Icon(
          icone,
          color: cor,
          size: 18,
        ),

        const SizedBox(width: 12),

        Text(texto),
      ],
    );
  }
}

// ============================================================

class PostoRota extends StatelessWidget {
  final String nome;
  final String preco;
  final String distancia;

  const PostoRota({
    super.key,
    required this.nome,
    required this.preco,
    required this.distancia,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Row(
        children: [

          const Icon(
            Icons.local_gas_station,
            color: roxo,
            size: 28,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  distancia,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Text(
            preco,
            style: const TextStyle(
              color: roxo,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          const Icon(
            Icons.chevron_right,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }
}

// ============================================================

class PostoCompleto extends StatelessWidget {
  final String nome;
  final String preco;
  final String distancia;
  final String avaliacao;
  final Uint8List? foto;

  const PostoCompleto({
    super.key,
    required this.nome,
    required this.preco,
    required this.distancia,
    required this.avaliacao,
    this.foto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Row(
        children: [

          Container(
            width: 50,
            height: 50,

            decoration: BoxDecoration(
              color: roxoClaro,
              borderRadius: BorderRadius.circular(14),
            ),

            clipBehavior: Clip.antiAlias,

            child: foto != null
                ? Image.memory(foto!, fit: BoxFit.cover)
                : const Icon(
                    Icons.local_gas_station,
                    color: roxo,
                  ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '⭐ $avaliacao • $distancia',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 4),

                const Text(
                  'Gasolina Comum',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          Text(
            preco,
            style: const TextStyle(
              color: roxo,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================

class PostoFavorito extends StatelessWidget {
  final String nome;
  final String preco;
  final String distancia;

  const PostoFavorito({
    super.key,
    required this.nome,
    required this.preco,
    required this.distancia,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Row(
        children: [

          const Icon(
            Icons.local_gas_station,
            color: roxo,
            size: 30,
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                Text(
                  '$distancia • Gasolina',
                  style: const TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          Column(
            children: [

              const Icon(
                Icons.favorite,
                color: roxo,
              ),

              Text(
                preco,
                style: const TextStyle(
                  color: roxo,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================

class CardPerfil extends StatelessWidget {
  final String titulo;
  final List<Widget> children;

  const CardPerfil({
    super.key,
    required this.titulo,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Padding(
            padding: const EdgeInsets.all(10),

            child: Text(
              titulo,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ),

          ...children,
        ],
      ),
    );
  }
}

// ============================================================

class OpcaoPerfil extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String? valor;
  final VoidCallback? onTap;

  const OpcaoPerfil({
    super.key,
    required this.icone,
    required this.titulo,
    this.valor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(
        icone,
        color: roxo,
      ),
      title: Text(titulo),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (valor != null)
            Text(
              valor!,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          const SizedBox(width: 5),
          const Icon(
            Icons.chevron_right,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MAPA VISUAL
// ============================================================

class MapaPainter extends CustomPainter {
  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Paint estrada = Paint()
      ..color = Colors.white
      ..strokeWidth = 35
      ..style = PaintingStyle.stroke;

    final Paint rua = Paint()
      ..color = const Color(0xFFD9D6DD)
      ..strokeWidth = 15
      ..style = PaintingStyle.stroke;

    final Paint parque = Paint()
      ..color = const Color(0xFFE0E9E1);

    // áreas verdes

    canvas.drawRect(
      Rect.fromLTWH(
        0,
        size.height * .45,
        size.width * .28,
        180,
      ),
      parque,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .72,
        size.height * .25,
        size.width * .3,
        160,
      ),
      parque,
    );

    // ruas

    final Path caminho = Path();

    caminho.moveTo(
      0,
      size.height * .55,
    );

    caminho.lineTo(
      size.width * .3,
      size.height * .48,
    );

    caminho.lineTo(
      size.width * .5,
      size.height * .6,
    );

    caminho.lineTo(
      size.width,
      size.height * .42,
    );

    canvas.drawPath(
      caminho,
      rua,
    );

    // estrada principal

    final Path estradaPrincipal = Path();

    estradaPrincipal.moveTo(
      0,
      size.height * .75,
    );

    estradaPrincipal.quadraticBezierTo(
      size.width * .3,
      size.height * .55,
      size.width * .55,
      size.height * .72,
    );

    estradaPrincipal.quadraticBezierTo(
      size.width * .75,
      size.height * .85,
      size.width,
      size.height * .65,
    );

    canvas.drawPath(
      estradaPrincipal,
      estrada,
    );
  }

  @override
  bool shouldRepaint(
    CustomPainter oldDelegate,
  ) {
    return false;
  }
}