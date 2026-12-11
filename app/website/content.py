import os
from datetime import datetime, timezone

SITE_CONFIG = {
    "company_name": "Melcombe Security",
    "tagline": "Security staffing at your beck and call.",
    "subtagline": "We can provide rapid support and SIA licensed officers throughout the UK.",
    "email": os.getenv("CONTACT_TO_EMAIL", "admin@melcombesecurity.co.uk"),
    "phone_display": "07392883493",
    "phone_href": "tel:+447392883493",
    "whatsapp_href": "https://wa.me/447392883493",
    "android_app_url": "https://play.google.com/store/apps/details?id=com.streamit.app",
    "ios_app_url": "https://apps.apple.com/gb/app/melcombe/id6759825587",
    "socials": {
        "facebook": "https://www.facebook.com/profile.php?id=100095056492780",
        "instagram": "https://www.instagram.com/melcombesecurity",
        "x": "https://x.com/MelSecurityUK",
    },
    "year": datetime.now(timezone.utc).year,
}

SERVICES = [
    {
        "index": "01",
        "title": "Static Guarding",
        "icon": "shield_lock",
        "image": "/public/images/corporate_atrium.jpg",
        "wide": True,
        "description": (
            "The safety and security of personnel, property and information directly impacts the daily "
            "operation of any business. Having security personnel, on-site and visible, can help to "
            "eliminate a variety of problems. Not only is your business protected from theft and burglary, "
            "but also from vagrancy, vandalism, and other disturbances that could end up costing you time and money."
        ),
    },
    {
        "index": "02",
        "title": "Uniformed Security",
        "icon": "verified_user",
        "image": "/public/f20859b1bfc0466c83972a811ac3f569.jpg",
        "wide": False,
        "description": (
            "Our services are available 24 hours a day, 7 days a week, to provide you with protection "
            "when and where you need it most. High quality security services you can rely on is what "
            "you will get with the Melcombe Security Team."
        ),
    },
    {
        "index": "03",
        "title": "Event Security Service",
        "icon": "stadium",
        "image": "/public/36bd813fd7b54c3ea44f9125d0f562a2.jpg",
        "wide": False,
        "description": (
            "Large groups of people require special attention and expertise. We have a long history "
            "servicing stadium, public space, and convention events."
        ),
    },
    {
        "index": "04",
        "title": "Door Supervisors",
        "icon": "sensor_door",
        "image": "/public/images/event_stadium.jpg",
        "wide": False,
        "description": (
            "Choose Melcombe Security to maintain safety within your event or venue and ensure that no "
            "unauthorised person enters. Our door supervisors also check that all employees, customers "
            "and guests comply with the site's rules of conduct."
        ),
    },
    {
        "index": "05",
        "title": "Retail Security",
        "icon": "storefront",
        "image": "/public/f2f2384f707c433c960a601b2d5c809b.jpg",
        "wide": False,
        "description": (
            "A Retail Security Officer primarily operates in preventing theft. This is typically by "
            "observing shoppers and identifying any irregular shoplifting activity. Ensuring public "
            "safety is key. Contact us for more information."
        ),
    },
    {
        "index": "06",
        "title": "Security Guard Service",
        "icon": "radar",
        "image": "/public/11062b_e20cd50c934144bc8b89f142274b2a45~mv2.jpg",
        "wide": True,
        "description": (
            "A Security Guard, or Security Officer, is responsible for safeguarding a person, building "
            "or valuable items. Their primary duties include checking and admitting visitors into a "
            "building, patrolling the premises at regular intervals and responding to any distress calls "
            "and alarms. Let us know how we can assist you today."
        ),
    },
]
