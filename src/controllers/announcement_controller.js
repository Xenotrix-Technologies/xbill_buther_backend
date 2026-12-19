const announcementRepository = require('../repositories/announcement_repository');

class AnnouncementController {
  async getAnnouncements(req, res, next) {
    try {
      const announcements = await announcementRepository.findAll();
      res.json({ success: true, data: announcements });
    } catch (err) {
      next(err);
    }
  }

  async getActiveAnnouncements(req, res, next) {
    try {
      const active = await announcementRepository.findActive();
      res.json({ success: true, data: active });
    } catch (err) {
      next(err);
    }
  }

  async createAnnouncement(req, res, next) {
    try {
      const announcement = await announcementRepository.create(req.body);
      res.status(201).json({ success: true, message: 'Platform announcement broadcasted', data: announcement });
    } catch (err) {
      next(err);
    }
  }

  async updateAnnouncement(req, res, next) {
    try {
      const { id } = req.params;
      const announcement = await announcementRepository.update(id, req.body);
      res.json({ success: true, message: 'Announcement updated', data: announcement });
    } catch (err) {
      next(err);
    }
  }

  async deleteAnnouncement(req, res, next) {
    try {
      const { id } = req.params;
      const deleted = await announcementRepository.delete(id);
      res.json({ success: true, message: 'Announcement removed', data: deleted });
    } catch (err) {
      next(err);
    }
  }
}

module.exports = new AnnouncementController();
