const express = require('express');
const router = express.Router();
const announcementController = require('../controllers/announcement_controller');

router.get('/', announcementController.getAnnouncements);
router.get('/active', announcementController.getActiveAnnouncements);
router.post('/', announcementController.createAnnouncement);
router.put('/:id', announcementController.updateAnnouncement);
router.delete('/:id', announcementController.deleteAnnouncement);

module.exports = router;
