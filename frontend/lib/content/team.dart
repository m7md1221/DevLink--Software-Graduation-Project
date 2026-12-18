/// The people behind DevLink, shown on the landing page ("The team") and on the About page.
/// Real content: not behind DEMO_CONTENT. Each text is (English, Arabic).
class TeamMember {
  final (String, String) name;
  final (String, String) role;
  final String photo;
  final String linkedIn;

  const TeamMember({required this.name, required this.role, required this.photo, required this.linkedIn});

  String nameIn(bool arabic) => arabic ? name.$2 : name.$1;
  String roleIn(bool arabic) => arabic ? role.$2 : role.$1;
}

// TODO(team): replace the neutral role lines below with each person's own (English, Arabic).
const _defaultRole = ('Software engineer', 'مهندس برمجيات');

const teamMembers = <TeamMember>[
  TeamMember(
    name: ('Mohammad Dawabsheh', 'محمد دوابشة'),
    role: _defaultRole,
    photo: 'assets/team/mohammad.webp',
    linkedIn: 'https://www.linkedin.com/in/mohammad-dawabsheh-193050308/',
  ),
  TeamMember(
    name: ('Eyas Abu Saeed', 'إياس أبو سعيد'),
    role: _defaultRole,
    photo: 'assets/team/eyas.webp',
    linkedIn: 'https://www.linkedin.com/in/eyas-abu-saeed-674319367/',
  ),
];
