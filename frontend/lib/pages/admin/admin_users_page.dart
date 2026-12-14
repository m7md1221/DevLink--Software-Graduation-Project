import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';
import '../../services/api_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  List<dynamic> _allUsers = [];
  List<dynamic> _filteredUsers = [];
  bool _isLoading = true;
  String _selectedFilter = 'All Users';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getAllUsers();
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (result.success) {
        _allUsers = result.data?['users'] as List? ?? [];
        _applyFilter();
      } else {
        _allUsers = [];
        _filteredUsers = [];
      }
    });
  }

  void _applyFilter() {
    List<dynamic> filtered = _allUsers;

    if (_selectedFilter == 'Customers') {
      filtered = filtered.where((u) => u['userType'] == 'Customer').toList();
    } else if (_selectedFilter == 'Programmers') {
      filtered = filtered.where((u) => u['userType'] == 'Programmer').toList();
    }

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((u) {
        final email = (u['email'] ?? '').toString().toLowerCase();
        final nickname = (u['profile']?['nickname'] ?? '').toString().toLowerCase();
        return email.contains(query) || nickname.contains(query);
      }).toList();
    }

    setState(() => _filteredUsers = filtered);
  }

  // ============================================
  // إضافة مستخدم (Create)
  // ============================================
  Future<void> _showAddUserDialog() async {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedType = 'Customer';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(tr('Add new user'), style: const TextStyle(fontWeight: FontWeight.w700)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(labelText: tr('Email')),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: tr('Password')),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(labelText: tr('User type')),
                  items: ['Customer', 'Programmer', 'Admin'].map((t) {
                    return DropdownMenuItem(value: t, child: Text(tr(t)));
                  }).toList(),
                  onChanged: (v) => setState(() => selectedType = v!),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('Cancel')),
              ),
              ElevatedButton(
                onPressed: () {
                  if (emailController.text.trim().isEmpty || passwordController.text.isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Text(tr('Create')),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;

    final result = await ApiService.createUser(
      email: emailController.text.trim(),
      password: passwordController.text,
      userType: selectedType,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message), backgroundColor: result.success ? context.dl.success : context.cs.error),
    );

    if (result.success) _loadUsers();
  }

  // ============================================
  // تعديل مستخدم (Update)
  // ============================================
  Future<void> _showUpdateUserDialog(dynamic user) async {
    final id = user['id'] as int;
    final emailController = TextEditingController(text: user['email']);
    final passwordController = TextEditingController();
    String selectedType = user['userType'] ?? 'Customer';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(tr('Update user'), style: const TextStyle(fontWeight: FontWeight.w700)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(labelText: tr('Email')),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: tr('New Password (Optional)')),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(labelText: tr('User type')),
                  items: ['Customer', 'Programmer', 'Admin'].map((t) {
                    return DropdownMenuItem(value: t, child: Text(tr(t)));
                  }).toList(),
                  onChanged: (v) => setState(() => selectedType = v!),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('Cancel')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(tr('Update')),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;

    final result = await ApiService.updateUser(
      id: id,
      email: emailController.text.trim(),
      password: passwordController.text.isEmpty ? null : passwordController.text,
      userType: selectedType,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message), backgroundColor: result.success ? context.dl.success : context.cs.error),
    );

    if (result.success) _loadUsers();
  }

  // ============================================
  // حذف مستخدم (Delete)
  // ============================================
  Future<void> _deleteUser(dynamic user) async {
    final id = user['id'] as int;
    final email = user['email'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Delete user'), style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(trf('Are you sure you want to delete {email}?', {'email': email})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: context.cs.error),
            child: Text(tr('Delete'), style: TextStyle(color: context.cs.onPrimary)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await ApiService.deleteUser(id);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message), backgroundColor: result.success ? context.dl.success : context.cs.error),
    );

    if (result.success) _loadUsers();
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Admin':
        return context.cs.primary;
      case 'Customer':
        return context.dl.success;
      case 'Programmer':
        return context.cs.primary;
      default:
        return context.cs.outline;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'Admin':
        return Icons.admin_panel_settings_rounded;
      case 'Customer':
        return Icons.person_rounded;
      case 'Programmer':
        return Icons.code_rounded;
      default:
        return Icons.person_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: DevLinkTokens.elevationNone,
        leading: IconButton(
          tooltip: tr('Back'),
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
        ),
        title: Text(
          tr('User management'),
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh'),
            onPressed: _loadUsers,
            icon: Icon(Icons.refresh_rounded, color: textPrimary),
          ),
          IconButton(
            tooltip: tr('Add user'),
            onPressed: _showAddUserDialog,
            icon: Icon(Icons.add_rounded, color: context.cs.primary),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => _applyFilter(),
                      style: TextStyle(color: textPrimary),
                      decoration: InputDecoration(
                        hintText: tr('Search by email or nickname...'),
                        hintStyle: TextStyle(color: textSecondary),
                        prefixIcon: Icon(Icons.search_rounded, color: textSecondary),
                        filled: true,
                        fillColor: cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          borderSide: BorderSide(color: context.cs.primary, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: DevLinkTokens.spaceMd),
                    Row(
                      children: ['All Users', 'Customers', 'Programmers'].map((f) {
                        final selected = _selectedFilter == f;
                        final color = f == 'All Users'
                            ? context.cs.primary
                            : f == 'Customers'
                                ? context.dl.success
                                : context.cs.primary;

                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceSm),
                          child: InkWell(
                            onTap: () {
                              setState(() => _selectedFilter = f);
                              _applyFilter();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceSm),
                              decoration: BoxDecoration(
                                color: selected ? color : color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                border: Border.all(color: color.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                tr(f),
                                style: TextStyle(
                                  fontSize: DevLinkTokens.fontMicro,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? context.cs.onPrimary : color,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const DLSkeletonPage()
                    : _filteredUsers.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.people_outline_rounded, size: DevLinkTokens.iconHero, color: textSecondary),
                                const SizedBox(height: DevLinkTokens.spaceMd),
                                Text(
                                  tr('No users found'),
                                  style: TextStyle(fontSize: DevLinkTokens.fontTitle, fontWeight: FontWeight.w700, color: textPrimary),
                                ),
                                const SizedBox(height: DevLinkTokens.spaceXs),
                                Text(
                                  tr('Try adjusting your search or filters'),
                                  style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            color: context.cs.primary,
                            onRefresh: _loadUsers,
                            child: DLGridBackdrop(
                                child: ListView.builder(
                              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.space2xl),
                              itemCount: _filteredUsers.length,
                              itemBuilder: (_, i) {
                                final user = _filteredUsers[i];
                                final type = (user['userType'] ?? 'Unknown').toString();
                                final typeColor = _getTypeColor(type);
                                final profile = user['profile'];
                                final nickname = profile?['nickname'] ?? tr('No nickname');

                                return Container(
                                  margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
                                  padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                                  decoration: BoxDecoration(
                                    color: cardColor,
                                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: typeColor.withValues(alpha: 0.12),
                                          border: Border.all(color: typeColor, width: 2),
                                        ),
                                        child: Icon(_getTypeIcon(type), color: typeColor, size: DevLinkTokens.iconMd),
                                      ),
                                      const SizedBox(width: DevLinkTokens.spaceMd),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              user['email'] ?? '',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: textPrimary),
                                            ),
                                            const SizedBox(height: DevLinkTokens.space2xs),
                                            Text(
                                              nickname,
                                              style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                                        decoration: BoxDecoration(
                                          color: typeColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                        ),
                                        child: Text(
                                          type,
                                          style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: typeColor),
                                        ),
                                      ),
                                      const SizedBox(width: DevLinkTokens.spaceSm),
                                      IconButton(
                                        tooltip: tr('Edit'),
                                        icon: Icon(Icons.edit_rounded, color: context.cs.primary, size: DevLinkTokens.iconMd),
                                        onPressed: () => _showUpdateUserDialog(user),
                                      ),
                                      IconButton(
                                        tooltip: tr('Delete'),
                                        icon: Icon(Icons.delete_rounded, color: context.cs.error, size: DevLinkTokens.iconMd),
                                        onPressed: () => _deleteUser(user),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            )),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
