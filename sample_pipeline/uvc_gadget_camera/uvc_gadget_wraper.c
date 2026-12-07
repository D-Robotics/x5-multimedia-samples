#include <dirent.h>
#include <stdio.h>
#include <string.h>

#include "uvc_gadget_wraper.h"

/* uvc gadget nodes are numbered dynamically; locate them via function_name */
static char *uvc_gadget_find_video_device(void)
{
	static char devname[40];
	char path[128];
	char name[64];
	struct dirent *de;
	DIR *dir;
	FILE *fp;

	dir = opendir("/sys/class/video4linux");
	if (!dir)
		return NULL;

	while ((de = readdir(dir)) != NULL) {
		if (strncmp(de->d_name, "video", 5) != 0)
			continue;

		snprintf(path, sizeof(path),
			 "/sys/class/video4linux/%.32s/function_name", de->d_name);
		fp = fopen(path, "r");
		if (!fp)
			continue;

		if (fgets(name, sizeof(name), fp) != NULL) {
			fclose(fp);
			closedir(dir);
			name[strcspn(name, "\n")] = '\0';
			snprintf(devname, sizeof(devname), "/dev/%.32s", de->d_name);
			printf("found uvc gadget video device: %s (function: %s)\n",
			       devname, name);
			return devname;
		}
		fclose(fp);
	}
	closedir(dir);

	return NULL;
}

struct uvc_context *uvc_gadget_create_and_start(uvc_gadget_camera_info_t *camera_info){
	struct uvc_context *ctx = NULL;
    struct uvc_params params;
    char *devname;
    uvc_gadget_user_params_init(&params);
    params.io_method = 0; //mmap
    params.speed = 3;   // ?
    params.mult = 2;   // ?

	params.format = 1;   //NV12
	params.width = camera_info->frame_width;
	params.height = camera_info->frame_height;

	devname = uvc_gadget_find_video_device();
	if (devname == NULL) {
		fprintf(stderr, "no uvc gadget video device, check "
			"`usb-gadget.sh start uvc isoc`\n");
		return NULL;
	}

	if (uvc_gadget_init(&ctx, devname, NULL, &params)) {
		fprintf(stderr, "uvc_gadget_init failed\n");
		return NULL;
	}

	//callback
    uvc_set_prepare_data_handler(ctx, camera_info->prepare_frame_cb.cb, camera_info->prepare_frame_cb.userdata);
    uvc_set_release_data_handler(ctx, camera_info->release_frame_cb.cb, camera_info->release_frame_cb.userdata);
    uvc_set_streamon_handler(ctx, camera_info->stream_on_or_off_cb.cb, camera_info->stream_on_or_off_cb.userdata);

	if (uvc_gadget_start(ctx) < 0) {
		fprintf(stderr, "uvc_gadget_start failed\n");
		return NULL;
	}
	return ctx;
}

void uvc_gadget_destroy_and_stop(struct uvc_context *ctx){
	if (uvc_gadget_stop(ctx) < 0)
		fprintf(stderr, "uvc_gdaget_stop failed\n");
	uvc_gadget_deinit(ctx);
}
