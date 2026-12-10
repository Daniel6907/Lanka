export type Role = 'BA' | 'PM' | 'Frontend' | 'Backend' | 'DevOps' | 'QA' | 'Designer'

export const ROLES: Role[] = ['BA', 'PM', 'Frontend', 'Backend', 'DevOps', 'QA', 'Designer']

export const ROLE_LABELS: Record<Role, string> = {
  BA: 'Бізнес-аналітик',
  PM: 'Проєктний менеджер',
  Frontend: 'Frontend',
  Backend: 'Backend',
  DevOps: 'DevOps',
  QA: 'QA',
  Designer: 'UI/UX дизайнер',
}

export interface Member {
  name: string
  role: Role
  course: number
}

export interface Team {
  id: number
  title: string
  description: string
  discipline: string
  stack: string[]
  members: Member[]
  openRoles: Role[]
  deadline: string
  createdAt: string
}

export interface Application {
  teamId: number
  role: Role
  message: string
  status: 'pending' | 'accepted' | 'rejected'
  date: string
}

export const TEAMS: Team[] = [
  {
    id: 1,
    title: 'StudyBuddy — трекер підготовки до сесії',
    description: 'Веб-застосунок, де студенти планують підготовку до іспитів, діляться конспектами і бачать прогрес групи. MVP: календар, чек-листи тем, спільні нотатки.',
    discipline: 'Менеджмент проєктів ПЗ',
    stack: ['React', 'NestJS', 'PostgreSQL'],
    members: [
      { name: 'Олена К.', role: 'PM', course: 3 },
      { name: 'Максим Т.', role: 'Frontend', course: 3 },
    ],
    openRoles: ['Backend', 'QA'],
    deadline: '2027-01-20',
    createdAt: '2026-12-02',
  },
  {
    id: 2,
    title: 'CampusMap — інтерактивна мапа корпусів',
    description: 'Мапа університету з пошуком аудиторій, розкладом і маршрутами між корпусами. Інтеграція з розкладом через API.',
    discipline: 'Розробка веб-додатків',
    stack: ['Vue', 'Nuxt', 'Leaflet', 'Node.js'],
    members: [
      { name: 'Андрій Б.', role: 'Frontend', course: 2 },
      { name: 'Ірина С.', role: 'Designer', course: 2 },
      { name: 'Тарас Г.', role: 'Backend', course: 3 },
    ],
    openRoles: ['DevOps'],
    deadline: '2027-02-10',
    createdAt: '2026-11-28',
  },
  {
    id: 3,
    title: 'MedQueue — електронна черга в клініці',
    description: 'Система запису пацієнтів з відображенням черги в реальному часі та SMS-нагадуваннями. Спільний проєкт з медичним факультетом.',
    discipline: 'Конструювання ПЗ',
    stack: ['Python', 'Django', 'React', 'Redis'],
    members: [
      { name: 'Софія Л.', role: 'BA', course: 4 },
    ],
    openRoles: ['PM', 'Backend', 'Frontend'],
    deadline: '2027-03-01',
    createdAt: '2026-12-08',
  },
  {
    id: 4,
    title: 'EcoPoints — гейміфікація сортування сміття',
    description: 'Мобільний веб-застосунок: скануєш QR на контейнері — отримуєш бали, обмінюєш на знижки в кафе біля університету.',
    discipline: 'UI/UX-дизайн',
    stack: ['Flutter', 'Firebase'],
    members: [
      { name: 'Діана П.', role: 'Designer', course: 3 },
      { name: 'Олег М.', role: 'Frontend', course: 3 },
    ],
    openRoles: ['Backend', 'BA'],
    deadline: '2027-01-30',
    createdAt: '2026-12-05',
  },
  {
    id: 5,
    title: 'SecureVault — менеджер паролів для команд',
    description: 'Шифрований менеджер секретів для студентських команд: спільні доступи до репозиторіїв, хмари і сервісів з журналом дій.',
    discipline: 'Безпека програм та даних',
    stack: ['Go', 'PostgreSQL', 'Docker'],
    members: [
      { name: 'Віктор Р.', role: 'Backend', course: 4 },
      { name: 'Назар Ф.', role: 'DevOps', course: 4 },
    ],
    openRoles: ['Frontend', 'QA'],
    deadline: '2027-02-20',
    createdAt: '2026-11-30',
  },
  {
    id: 6,
    title: 'AI-Конспект — розшифровка лекцій',
    description: 'Завантажуєш запис лекції — отримуєш текст, короткий конспект і питання для самоперевірки.',
    discipline: 'Основи роботи з нейронними мережами',
    stack: ['Python', 'FastAPI', 'Next.js'],
    members: [
      { name: 'Юлія Д.', role: 'PM', course: 2 },
      { name: 'Роман К.', role: 'Backend', course: 3 },
      { name: 'Марта В.', role: 'Frontend', course: 2 },
    ],
    openRoles: ['QA', 'Designer'],
    deadline: '2027-01-25',
    createdAt: '2026-12-09',
  },
]
