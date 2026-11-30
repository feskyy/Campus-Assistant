abstract final class Routes {
  static const login = 'login',
      home = 'home',
      tasks = 'tasks',
      schedule = 'schedule',
      feed = 'feed',
      map = 'map',
      profile = 'profile';
  static const news = 'news',
      event = 'event',
      lesson = 'lesson',
      subject = 'subject',
      teacher = 'teacher';
  static const paths = <String, String>{
    login: '/login',
    home: '/home',
    tasks: '/home/tasks',
    schedule: '/schedule',
    feed: '/feed',
    map: '/map',
    profile: '/profile',
    news: '/news/:id',
    event: '/event/:id',
    lesson: '/lesson/:id',
    subject: '/subject/:id',
    teacher: '/teacher/:id',
  };
}
