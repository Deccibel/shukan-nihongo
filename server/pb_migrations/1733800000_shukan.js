/// <reference path="../pb_data/types.d.ts" />
// Shūkan Nihongo : comptes + progression de chaque élève.
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  users.createRule = null;            // pas d'inscription publique : tu crées les comptes dans l'admin
  users.authToken.duration = 7776000; // reste connecté 90 jours
  app.save(users);

  const progress = new Collection({
    type: "base",
    name: "progress",
    listRule: "user = @request.auth.id",
    viewRule: "user = @request.auth.id",
    createRule: "@request.auth.id != '' && user = @request.auth.id",
    updateRule: "user = @request.auth.id && @request.body.user:isset = false",
    deleteRule: null,
    fields: [
      { name: "user", type: "relation", required: true, collectionId: users.id, maxSelect: 1, cascadeDelete: true },
      { name: "data", type: "json", maxSize: 5000000 },
      { name: "created", type: "autodate", onCreate: true },
      { name: "updated", type: "autodate", onCreate: true, onUpdate: true },
    ],
    indexes: ["CREATE UNIQUE INDEX idx_progress_user ON progress (user)"],
  });
  app.save(progress);
}, (app) => {
  app.delete(app.findCollectionByNameOrId("progress"));
});
