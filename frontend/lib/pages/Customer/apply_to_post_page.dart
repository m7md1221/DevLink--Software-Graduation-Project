import 'package:flutter/material.dart';
import '../../services/post_service.dart';
import '../../widgets/custom_toast.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ApplyToPostPage extends StatefulWidget {
  final int postId;
  final int programmerId;
  final String postAuthorName;
  final String? postContent;
  final String? requiredFramework;

  const ApplyToPostPage({
    super.key,
    required this.postId,
    required this.programmerId,
    required this.postAuthorName,
    this.postContent,
    this.requiredFramework,
  });

  @override
  State<ApplyToPostPage> createState() => _ApplyToPostPageState();
}

class _ApplyToPostPageState extends State<ApplyToPostPage> {
  final _formKey = GlobalKey<FormState>();
  final _proposalController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();

  String? _selectedFramework;
  bool _isSubmitting = false;

  final List<String> _frameworks = [
    'Flutter',
    'React',
    'Angular',
    'Vue',
    'Node.js',
    '.NET',
    'Django',
    'Laravel',
    'Spring Boot',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.requiredFramework != null) {
      _selectedFramework = widget.requiredFramework;
    }
  }

  @override
  void dispose() {
    _proposalController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    double? price;
    if (_priceController.text.trim().isNotEmpty) {
      price = double.tryParse(_priceController.text.trim());
    }

    final result = await PostService.applyToPost(
      postId: widget.postId,
      programmerId: widget.programmerId,
      proposal: _proposalController.text.trim(),
      price: price,
      duration: _durationController.text.trim().isEmpty
          ? null
          : _durationController.text.trim(),
      framework: _selectedFramework,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      _showSuccessDialog();
    } else {
      CustomToast.show(context, result['message'] ?? 'Failed', isError: true);
    }
  }

  void _showSuccessDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary =
        context.cs.onSurface;
    final textSecondary =
        context.cs.onSurfaceVariant;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        child: Padding(
          padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                decoration: BoxDecoration(
                  color: context.dl.success.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_circle_rounded,
                    color: context.dl.success, size: DevLinkTokens.iconHero),
              ),
              const SizedBox(height: DevLinkTokens.spaceLg),
              Text(
                'Application Sent!',
                style: TextStyle(
                    fontSize: DevLinkTokens.fontTitleLarge,
                    fontWeight: FontWeight.w700,
                    color: textPrimary),
              ),
              const SizedBox(height: DevLinkTokens.spaceSm),
              Text(
                'Your proposal has been submitted. The post owner will review it soon.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary, height: 1.5),
              ),
              const SizedBox(height: DevLinkTokens.spaceXl),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pop(context, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.cs.primary,
                    foregroundColor: context.cs.onPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                  ),
                  child: const Text('Got it',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontLabel)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary =
        context.cs.onSurface;
    final textSecondary =
        context.cs.onSurfaceVariant;
    final borderColor =
        context.cs.outlineVariant;
    final inputFill =
        context.cs.surface;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: DevLinkTokens.elevationNone,
        leading: IconButton(tooltip: 'Back', 
          onPressed: () => Navigator.pop(context, false),
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
        ),
        title: Text(
          'Apply to post',
          style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: DevLinkTokens.fontTitle),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Post owner card
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                            decoration: BoxDecoration(
                              color: context.cs.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                            ),
                            child: Icon(Icons.person_rounded,
                                color: context.cs.primary, size: DevLinkTokens.iconSm),
                          ),
                          const SizedBox(width: DevLinkTokens.spaceSm),
                          Expanded(
                            child: Text(
                              widget.postAuthorName,
                              style: TextStyle(
                                  fontSize: DevLinkTokens.fontLabel,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary),
                            ),
                          ),
                        ],
                      ),
                      if (widget.postContent != null &&
                          widget.postContent!.trim().isNotEmpty) ...[
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        Text(
                          widget.postContent!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: DevLinkTokens.fontCaption,
                              color: textSecondary,
                              height: 1.4),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),

                // Proposal
                Text(
                  'Your Proposal *',
                  style: TextStyle(
                      fontSize: DevLinkTokens.fontLabel,
                      fontWeight: FontWeight.w700,
                      color: textPrimary),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  child: TextFormField(
                    controller: _proposalController,
                    maxLines: 6,
                    maxLength: 2000,
                    style: TextStyle(
                        color: textPrimary, fontSize: DevLinkTokens.fontLabel, height: 1.5),
                    decoration: InputDecoration(
                      hintText:
                          'Tell the post owner how you can help, your experience, and your plan...',
                      hintStyle:
                          TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                      counterStyle:
                          TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontMicro),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Proposal is required';
                      }
                      if (v.trim().length < 20) {
                        return 'Please write at least 20 characters';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),

                // Framework
                Text(
                  'Framework',
                  style: TextStyle(
                      fontSize: DevLinkTokens.fontLabel,
                      fontWeight: FontWeight.w700,
                      color: textPrimary),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                if (widget.requiredFramework != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(
                      color: context.cs.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      border: Border.all(
                          color: context.cs.primary.withOpacity(0.3),
                          width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lock_rounded,
                            color: context.cs.primary, size: DevLinkTokens.iconMd),
                        const SizedBox(width: DevLinkTokens.spaceSm),
                        Expanded(
                          child: Text(
                            widget.requiredFramework!,
                            style: TextStyle(
                                fontSize: DevLinkTokens.fontLabel,
                                fontWeight: FontWeight.w700,
                                color: context.cs.primary),
                          ),
                        ),
                        Text(
                          'REQUIRED',
                          style: TextStyle(
                              fontSize: DevLinkTokens.fontMicro,
                              fontWeight: FontWeight.w700,
                              color: context.cs.primary,
                              letterSpacing: 0),
                        ),
                      ],
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: _selectedFramework,
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: 'Select Framework (Optional)',
                      hintStyle:
                          TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                      prefixIcon: Icon(Icons.code_rounded,
                          color: context.cs.primary, size: DevLinkTokens.iconMd),
                      filled: true,
                      fillColor: inputFill,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceLg),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        borderSide:
                            BorderSide(color: borderColor, width: 1.4),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        borderSide: BorderSide(
                            color: context.cs.primary, width: 2),
                      ),
                    ),
                    items: _frameworks.map((f) {
                      return DropdownMenuItem<String>(
                        value: f,
                        child: Text(f,
                            style: TextStyle(
                                fontSize: DevLinkTokens.fontLabel, color: textPrimary)),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _selectedFramework = v),
                  ),
                const SizedBox(height: DevLinkTokens.spaceLg),

                // Price
                Text(
                  'Price (Optional)',
                  style: TextStyle(
                      fontSize: DevLinkTokens.fontLabel,
                      fontWeight: FontWeight.w700,
                      color: textPrimary),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                TextFormField(
                  controller: _priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: DevLinkTokens.fontLabel,
                      fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'e.g. 500',
                    hintStyle:
                        TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                    prefixIcon: Icon(Icons.attach_money_rounded,
                        color: context.dl.success, size: DevLinkTokens.iconMd),
                    filled: true,
                    fillColor: inputFill,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceLg),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      borderSide: BorderSide(color: borderColor, width: 1.4),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      borderSide: BorderSide(
                          color: context.cs.primary, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),

                // Duration
                Text(
                  'Estimated Duration (Optional)',
                  style: TextStyle(
                      fontSize: DevLinkTokens.fontLabel,
                      fontWeight: FontWeight.w700,
                      color: textPrimary),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                TextFormField(
                  controller: _durationController,
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: DevLinkTokens.fontLabel,
                      fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'e.g. 2 weeks',
                    hintStyle:
                        TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                    prefixIcon: Icon(Icons.schedule_rounded,
                        color: context.dl.warning, size: DevLinkTokens.iconMd),
                    filled: true,
                    fillColor: inputFill,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceLg),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      borderSide: BorderSide(color: borderColor, width: 1.4),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      borderSide: BorderSide(
                          color: context.cs.primary, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: DevLinkTokens.space2xl),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: Container(
                    decoration: BoxDecoration(color: context.cs.primary, 
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      
                      
                    ),
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: context.cs.onPrimary,
                        shadowColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                      ),
                      child: _isSubmitting
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: context.cs.onPrimary),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.send_rounded, size: DevLinkTokens.iconMd),
                                SizedBox(width: DevLinkTokens.spaceSm),
                                Text(
                                  'SUBMIT APPLICATION',
                                  style: TextStyle(
                                      fontSize: DevLinkTokens.fontLabel,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0),
                                ),
                              ],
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
}