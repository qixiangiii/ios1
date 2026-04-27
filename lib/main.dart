import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '接口流程工作台',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff2563eb),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xfff7f9fc),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: const WorkflowDashboard(),
    );
  }
}

class WorkflowDashboard extends StatefulWidget {
  const WorkflowDashboard({super.key});

  @override
  State<WorkflowDashboard> createState() => _WorkflowDashboardState();
}

class _WorkflowDashboardState extends State<WorkflowDashboard> {
  final TextEditingController _phoneController = TextEditingController(
    text: '13800138000',
  );
  final TextEditingController _codeController = TextEditingController(
    text: '123456',
  );
  final TextEditingController _passwordPrefixController = TextEditingController(
    text: 'Sj',
  );

  int _selectedIndex = 0;

  ApiStep get _selectedStep => apiSteps[_selectedIndex];

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_refresh);
    _codeController.addListener(_refresh);
    _passwordPrefixController.addListener(_refresh);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _passwordPrefixController.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _copyPreview() async {
    await Clipboard.setData(ClipboardData(text: _buildPreview(_selectedStep)));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已复制当前请求预览')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('接口流程工作台'),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: _SourceBadge()),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 940;
            final content = isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 360, child: _buildLeftPane()),
                      const SizedBox(width: 16),
                      Expanded(child: _buildRightPane()),
                    ],
                  )
                : Column(
                    children: [
                      _buildLeftPane(compact: true),
                      const SizedBox(height: 16),
                      _buildRightPane(),
                    ],
                  );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Align(alignment: Alignment.topCenter, child: content),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLeftPane({bool compact = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _NoticePanel(),
        const SizedBox(height: 14),
        _InputPanel(
          phoneController: _phoneController,
          codeController: _codeController,
          passwordPrefixController: _passwordPrefixController,
        ),
        const SizedBox(height: 14),
        _MetricRow(
          total: apiSteps.length,
          backendOnly: apiSteps.where((step) => step.backendOnly).length,
          variables: workflowVariables.length,
        ),
        const SizedBox(height: 14),
        _StepList(
          steps: apiSteps,
          selectedIndex: _selectedIndex,
          compact: compact,
          onSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
      ],
    );
  }

  Widget _buildRightPane() {
    return _StepDetail(
      step: _selectedStep,
      preview: _buildPreview(_selectedStep),
      onCopy: _copyPreview,
    );
  }

  String _buildPreview(ApiStep step) {
    final phone = _phoneController.text.trim().isEmpty
        ? '{{MB1}}'
        : _phoneController.text.trim();
    final code = _codeController.text.trim().isEmpty
        ? '{{verificationCode}}'
        : _codeController.text.trim();
    final prefix = _passwordPrefixController.text.trim().isEmpty
        ? 'Sj'
        : _passwordPrefixController.text.trim();

    return step.previewBuilder(
      WorkflowValues(phone: phone, code: code, passwordPrefix: prefix),
    );
  }
}

class WorkflowValues {
  const WorkflowValues({
    required this.phone,
    required this.code,
    required this.passwordPrefix,
  });

  final String phone;
  final String code;
  final String passwordPrefix;
}

class ApiStep {
  const ApiStep({
    required this.order,
    required this.title,
    required this.method,
    required this.url,
    required this.purpose,
    required this.inputs,
    required this.outputs,
    required this.previewBuilder,
    required this.icon,
    required this.color,
    this.backendOnly = false,
    this.sensitive = false,
  });

  final int order;
  final String title;
  final String method;
  final String url;
  final String purpose;
  final List<String> inputs;
  final List<String> outputs;
  final String Function(WorkflowValues values) previewBuilder;
  final IconData icon;
  final Color color;
  final bool backendOnly;
  final bool sensitive;
}

final List<ApiStep> apiSteps = [
  ApiStep(
    order: 1,
    title: '预检查',
    method: 'GET',
    url: 'https://passport.xinpianchang.com/api/user-center/captcha/send',
    purpose: '集合里用作前置判断，并在脚本中读取数据库计数变量 S。',
    inputs: const ['S', '数据库计数'],
    outputs: const ['S'],
    icon: Icons.fact_check_outlined,
    color: const Color(0xff2563eb),
    backendOnly: true,
    previewBuilder: (_) => [
      'GET /api/user-center/captcha/send HTTP/1.1',
      'Host: passport.xinpianchang.com',
      '',
      '说明: 数据库连接与 SQL 查询应放在后端执行。',
    ].join('\n'),
  ),
  ApiStep(
    order: 2,
    title: '获取手机号',
    method: 'POST',
    url:
        'http://api.my531.com/GetPhone/?token=<server-token>&id=<project-id>&card=2',
    purpose: '原集合从接码服务读取手机号，并从返回文本中提取 MB1。',
    inputs: const ['server-token', 'project-id', 'card'],
    outputs: const ['MB1'],
    icon: Icons.phone_iphone_outlined,
    color: const Color(0xff059669),
    backendOnly: true,
    sensitive: true,
    previewBuilder: (_) => [
      'POST /GetPhone/?token=<server-token>&id=<project-id>&card=2 HTTP/1.1',
      'Host: api.my531.com',
      '',
      '解析规则: 匹配返回文本末尾的 |手机号，并写入 MB1。',
    ].join('\n'),
  ),
  ApiStep(
    order: 3,
    title: '检查用户名',
    method: 'POST',
    url: 'https://www.vcg.com/api/checkUsername',
    purpose: '把手机号作为 username 传入，读取响应 \$.status 到 mobileY。',
    inputs: const ['MB1', 'Cookie', 'Content-Type'],
    outputs: const ['mobileY'],
    icon: Icons.manage_search_outlined,
    color: const Color(0xff7c3aed),
    sensitive: true,
    previewBuilder: (values) => [
      'POST /api/checkUsername HTTP/1.1',
      'Host: www.vcg.com',
      'Content-Type: application/json',
      'Cookie: <server-session-cookie>',
      '',
      '{',
      '  "username": "${values.phone}"',
      '}',
      '',
      '提取: \$.status -> mobileY',
    ].join('\n'),
  ),
  ApiStep(
    order: 4,
    title: '发送验证码',
    method: 'POST',
    url: 'https://www.vcg.com/graphql/sendCode',
    purpose: '集合在 mobileY 通过后调用验证码发送接口，并断言 \$.status 等于 1。',
    inputs: const ['MB1', 'Cookie', 'Content-Type'],
    outputs: const ['status'],
    icon: Icons.sms_outlined,
    color: const Color(0xffea580c),
    sensitive: true,
    previewBuilder: (values) => [
      'POST /graphql/sendCode HTTP/1.1',
      'Host: www.vcg.com',
      'Content-Type: application/json',
      'Cookie: <server-session-cookie>',
      '',
      '{',
      '  "username": "${values.phone}",',
      '  "type": "mobile"',
      '}',
      '',
      '断言: \$.status == 1',
    ].join('\n'),
  ),
  ApiStep(
    order: 5,
    title: '查询短信',
    method: 'POST',
    url:
        'http://api.my531.com/GetMsg/?token=<server-token>&id=<project-id>&phone={{MB1}}',
    purpose: '原集合循环查询短信，匹配“验证码: 6位数字”并写入 verificationCode。',
    inputs: const ['server-token', 'project-id', 'MB1'],
    outputs: const ['verificationCode', 'lin'],
    icon: Icons.mark_chat_unread_outlined,
    color: const Color(0xff0891b2),
    backendOnly: true,
    sensitive: true,
    previewBuilder: (values) => [
      'POST /GetMsg/?token=<server-token>&id=<project-id>&phone=${values.phone} HTTP/1.1',
      'Host: api.my531.com',
      '',
      '未收到: 0|没有收到短信',
      '收到后: 使用正则 /验证码:\\s*(\\d{6})/ 提取验证码。',
    ].join('\n'),
  ),
  ApiStep(
    order: 6,
    title: '注册提交',
    method: 'POST',
    url: 'https://www.vcg.com/graphql/register',
    purpose: '原集合提交 username、password、code、type、source 并断言 \$.status 等于 1。',
    inputs: const ['MB1', 'verificationCode', 'Cookie', 'Content-Type'],
    outputs: const ['status'],
    icon: Icons.how_to_reg_outlined,
    color: const Color(0xffdc2626),
    sensitive: true,
    previewBuilder: (values) => [
      'POST /graphql/register HTTP/1.1',
      'Host: www.vcg.com',
      'Content-Type: application/json',
      'Cookie: <server-session-cookie>',
      '',
      '{',
      '  "username": "${values.phone}",',
      '  "password": "${values.passwordPrefix}${values.phone}",',
      '  "code": "${values.code}",',
      '  "type": "mobile",',
      '  "source": ""',
      '}',
      '',
      '断言: \$.status == 1',
    ].join('\n'),
  ),
  ApiStep(
    order: 7,
    title: '记录结果',
    method: 'SQL',
    url: 'mysql://<server-db>/视觉中国',
    purpose: '集合最后把手机号和密码组合写入 ID 表，这一步应只在可信后端执行。',
    inputs: const ['QSLIP', 'SQLNAME', 'SQLPS', 'NAME', 'MB1'],
    outputs: const ['ID.mobile'],
    icon: Icons.storage_outlined,
    color: const Color(0xff4b5563),
    backendOnly: true,
    sensitive: true,
    previewBuilder: (values) => [
      'INSERT INTO ID(mobile)',
      "VALUES (CONCAT('${values.phone}', ' ${values.passwordPrefix}', '${values.phone}'));",
      '',
      '说明: 数据库地址、用户名和密码不能放在 Flutter 客户端。',
    ].join('\n'),
  ),
];

const List<String> workflowVariables = [
  'MB1',
  'verificationCode',
  'mobileY',
  'S',
  'lin',
  'QSLIP',
  'SQLNAME',
  'SQLPS',
  'NAME',
];

class _SourceBadge extends StatelessWidget {
  const _SourceBadge();

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: const Icon(Icons.description_outlined, size: 18),
      label: const Text('Postman 参考'),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      backgroundColor: Colors.white,
    );
  }
}

class _NoticePanel extends StatelessWidget {
  const _NoticePanel();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xfffffbeb),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xfff59e0b)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: colors.tertiary),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '已按集合整理流程，但敏感 token、Cookie、接码和数据库操作都标记为后端执行。'
              '当前页面只做结构展示和请求预览，不在客户端保存密钥。',
            ),
          ),
        ],
      ),
    );
  }
}

class _InputPanel extends StatelessWidget {
  const _InputPanel({
    required this.phoneController,
    required this.codeController,
    required this.passwordPrefixController,
  });

  final TextEditingController phoneController;
  final TextEditingController codeController;
  final TextEditingController passwordPrefixController;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('本地变量', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              key: const Key('phoneField'),
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'MB1 手机号',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('codeField'),
              controller: codeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'verificationCode 验证码',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('passwordPrefixField'),
              controller: passwordPrefixController,
              decoration: const InputDecoration(
                labelText: '密码前缀',
                prefixIcon: Icon(Icons.password_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.total,
    required this.backendOnly,
    required this.variables,
  });

  final int total;
  final int backendOnly;
  final int variables;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            label: '步骤',
            value: '$total',
            icon: Icons.route_outlined,
            color: const Color(0xff2563eb),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricTile(
            label: '后端',
            value: '$backendOnly',
            icon: Icons.lock_outline,
            color: const Color(0xffdc2626),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricTile(
            label: '变量',
            value: '$variables',
            icon: Icons.data_object_outlined,
            color: const Color(0xff059669),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 92,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({
    required this.steps,
    required this.selectedIndex,
    required this.onSelected,
    this.compact = false,
  });

  final List<ApiStep> steps;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('流程步骤', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        ...List.generate(steps.length, (index) {
          final step = steps[index];
          final selected = selectedIndex == index;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: Key('step-${step.order}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => onSelected(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected
                      ? step.color.withValues(alpha: 0.08)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected
                        ? step.color
                        : Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: step.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(step.icon, color: step.color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${step.order}. ${step.title}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${step.method}  ${_shortUrl(step.url)}',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (step.backendOnly)
                      const Tooltip(
                        message: '建议放在后端执行',
                        child: Icon(Icons.lock_outline, size: 18),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _StepDetail extends StatelessWidget {
  const _StepDetail({
    required this.step,
    required this.preview,
    required this.onCopy,
  });

  final ApiStep step;
  final String preview;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: step.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(step.icon, color: step.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${step.order}. ${step.title}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          _MethodChip(method: step.method, color: step.color),
                          if (step.backendOnly)
                            const _FlagChip(
                              icon: Icons.lock_outline,
                              text: '后端执行',
                            ),
                          if (step.sensitive)
                            const _FlagChip(
                              icon: Icons.visibility_off_outlined,
                              text: '敏感脱敏',
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(step.purpose),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionLabel(
              icon: Icons.link_outlined,
              label: '接口地址',
              trailing: step.url,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...step.inputs.map(
                  (value) => _DataChip(label: '入参', value: value),
                ),
                ...step.outputs.map(
                  (value) => _DataChip(label: '出参', value: value),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.article_outlined, size: 18),
                const SizedBox(width: 8),
                Text('请求预览', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('复制'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _CodePreview(text: preview),
            const SizedBox(height: 16),
            const _BackendHint(),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.icon,
    required this.label,
    required this.trailing,
  });

  final IconData icon;
  final String label;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xfff8fafc),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text('$label：'),
          Expanded(
            child: SelectableText(
              trailing,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  const _MethodChip({required this.method, required this.color});

  final String method;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(method),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color),
      backgroundColor: color.withValues(alpha: 0.1),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w700),
    );
  }
}

class _FlagChip extends StatelessWidget {
  const _FlagChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(text),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      backgroundColor: Colors.white,
    );
  }
}

class _DataChip extends StatelessWidget {
  const _DataChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $value'),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      backgroundColor: Colors.white,
    );
  }
}

class _CodePreview extends StatelessWidget {
  const _CodePreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xff111827),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          text,
          style: const TextStyle(
            color: Color(0xffe5e7eb),
            fontFamily: 'monospace',
            fontSize: 13,
            height: 1.45,
          ),
        ),
      ),
    );
  }
}

class _BackendHint extends StatelessWidget {
  const _BackendHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xffecfeff),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xff06b6d4)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: Color(0xff0891b2)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '真实请求建议由后端代理完成：客户端只传业务输入，后端负责会话、限流、日志、密钥和数据库。'
              '这样能避免把 Cookie、token、数据库密码暴露到 App 包里。',
            ),
          ),
        ],
      ),
    );
  }
}

String _shortUrl(String url) {
  final cleaned = url.replaceAll(RegExp(r'^https?://'), '');
  final slashIndex = cleaned.indexOf('/');
  if (slashIndex == -1) return cleaned;
  return cleaned.substring(0, slashIndex);
}
