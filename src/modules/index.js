module.exports = [
  { paths: ['/auth'], router: require('./auth/routes/auth_routes') },
  { paths: ['/admin'], router: require('./admin/routes/admin_routes') },
  { paths: ['/shops', '/businesses'], router: require('./shops/routes/shop_routes') },
  { paths: ['/plans'], router: require('./plans/routes/plan_routes') },
  { paths: ['/subscriptions'], router: require('./subscriptions/routes/subscription_routes') },
  { paths: ['/payments'], router: require('./payments/routes/payment_routes') },
  { paths: ['/features'], router: require('./features/routes/feature_routes') },
  { paths: ['/announcements'], router: require('./announcements/routes/announcement_routes') },
  { paths: ['/system-health'], router: require('./system_health/routes/system_health_routes') },
];
