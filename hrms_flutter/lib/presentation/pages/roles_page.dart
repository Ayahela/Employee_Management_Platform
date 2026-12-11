import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../domain/entities/role.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';

class RolesPage extends StatefulWidget {
  const RolesPage({super.key});

  @override
  State<RolesPage> createState() => _RolesPageState();
}

class _RolesPageState extends State<RolesPage> {
  String _role = 'HR Manager';

  void _form(AppState state, [AppRole? role]) {
    formDialog(
      context,
      title: role == null ? 'Create new role' : 'Edit role',
      fields: [
        Field('name', 'Role name', required: true, initial: role?.name ?? ''),
        Field('description', 'Access description', type: FieldType.multiline, initial: role?.description ?? ''),
      ],
      validate: (v) => state.roles.any((r) => r != role && r.name == v['name']) ? 'A role with that name exists.' : null,
      onSubmit: (v) {
        state.update(() {
          if (role == null) {
            state.roles.add(AppRole(v['name']!, v['description']!, 0));
          } else {
            // Carry the permissions over to the new name.
            final old = state.permissionsFor(role.name);
            role
              ..name = v['name']!
              ..description = v['description']!;
            final next = state.permissionsFor(role.name);
            for (var i = 0; i < old.length; i++) {
              next[i] = List.of(old[i]);
            }
          }
        });
        setState(() => _role = v['name']!);
        toast('Role saved');
      },
    );
  }

  Widget _matrix(AppState state) {
    final permissions = state.permissionsFor(_role);
    Widget row(List<Widget> cells) => Row(children: [Expanded(flex: 3, child: cells.first), for (final c in cells.skip(1)) Expanded(child: Center(child: c))]);

    return LayoutBuilder(builder: (context, box) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: box.maxWidth < 620 ? 620 : box.maxWidth,
          child: Column(children: [
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.all(10),
              child: row([
                const Text('Module', style: TextStyle(fontWeight: FontWeight.w600)),
                for (final a in AppConstants.permissionActions) Text(a, style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
            for (var m = 0; m < AppConstants.permissionModules.length; m++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
                child: row([
                  Text(AppConstants.permissionModules[m]),
                  for (var a = 0; a < AppConstants.permissionActions.length; a++)
                    Checkbox(
                      semanticLabel: '${AppConstants.permissionModules[m]} ${AppConstants.permissionActions[a]}',
                      value: permissions[m][a],
                      onChanged: (v) => state.update(() => permissions[m][a] = v ?? false),
                    ),
                ]),
              ),
          ]),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.roles.any((r) => r.name == _role)) _role = state.roles.first.name;

    return PageBody(
      title: 'User Roles & Permissions',
      subtitle: 'Control who can see and change what.',
      actions: [FilledButton(onPressed: () => _form(state), child: const Text('Create role'))],
      children: [
        AppTable<AppRole>(
          title: 'Roles',
          rows: state.roles,
          minWidth: 800,
          searchText: (r) => r.name,
          columns: [
            Col('Role', (r) => textCell(r.name), flex: 13, sort: (r) => r.name),
            Col('Access', (r) => textCell(r.description), flex: 28),
            Col('Users', (r) => textCell('${r.users}'), flex: 6, sort: (r) => r.users),
            Col(
              'Actions',
              (r) => Wrap(spacing: 4, runSpacing: 4, children: [
                SmallButton('Permissions', () => setState(() => _role = r.name)),
                SmallButton('Edit', () => _form(state, r)),
                SmallButton(
                  'Delete',
                  () => confirmDialog(context, title: 'Delete role?', message: '${r.name} will be removed.', confirmLabel: 'Delete', danger: true, onConfirm: () {
                    if (r.users > 0) {
                      toast('Move its ${r.users} users to another role first');
                      return;
                    }
                    deleteWithUndo<AppRole>(
                      onUpdate: state.update,
                      rows: state.roles,
                      row: r,
                      message: 'Role deleted',
                      commit: () async => null,
                    );
                  }),
                  danger: true,
                ),
              ]),
              flex: 19,
            ),
          ],
        ),
        AppCard(
          title: 'Permissions matrix: $_role',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final r in state.roles) ChoiceChip(label: Text(r.name), selected: r.name == _role, onSelected: (_) => setState(() => _role = r.name)),
            ]),
            const SizedBox(height: 12),
            _matrix(state),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              FilledButton(onPressed: () => toast('Permissions saved for $_role'), child: const Text('Save permissions')),
              OutlinedButton(onPressed: () => state.resetPermissions(_role), child: const Text('Reset to default')),
            ]),
          ]),
        ),
      ],
    );
  }
}
