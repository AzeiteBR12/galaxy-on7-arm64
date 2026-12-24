/* força o compilador a descrever cada estrutura usada nos comandos da câmera */
#undef CONFIG_COMPAT
#include <linux/types.h>
#include <linux/time.h>
#include <linux/videodev2.h>
#include <media/msm_cam_sensor.h>
#include <media/msmb_camera.h>
#include <media/msmb_generic_buf_mgr.h>
#include <media/msmb_isp.h>
#include <media/msmb_ispif.h>
#include <media/msmb_pproc.h>
#include <media/msm_jpeg.h>
#define V(t,n) t n = {0}
V(struct sensorb_cfg_data, a1); V(struct msm_camera_sensor_slave_info, a2);
V(struct msm_sensor_power_setting, a3); V(struct msm_camera_i2c_reg_setting, a4);
V(struct msm_camera_i2c_burst_reg_array, a5); V(struct msm_camera_i2c_reg_array, a6);
V(struct msm_camera_i2c_seq_reg_setting, a7); V(struct msm_camera_i2c_seq_reg_array, a8);
V(struct msm_camera_i2c_array_write_config, a9); V(struct msm_camera_i2c_read_config, a10);
V(struct csid_cfg_data, b1); V(struct msm_camera_csid_params, b2); V(struct msm_camera_csid_vc_cfg, b3);
V(struct csiphy_cfg_data, b4); V(struct msm_camera_csiphy_params, b5); V(struct msm_camera_csi_lane_params, b6);
V(struct msm_eeprom_cfg_data, c1); V(struct sensor_init_cfg_data, c2); V(struct ioctl_native_cmd, c3);
V(struct msm_camera_led_cfg_t, c4); V(struct msm_ois_cfg_data, c5);
V(struct msm_actuator_cfg_data, d1); V(struct msm_actuator_reg_params_t, d2); V(struct reg_settings_t, d3);
V(struct region_params_t, d4); V(struct damping_params_t, d5);
V(struct ispif_cfg_data, e1);
V(struct msm_vfe_cfg_cmd2, f1); V(struct msm_vfe_cfg_cmd_list, f2); V(struct msm_vfe_reg_cfg_cmd, f3);
V(struct msm_isp_buf_request, f4); V(struct msm_isp_qbuf_info, f5); V(struct msm_vfe_axi_stream_request_cmd, f6);
V(struct msm_vfe_axi_stream_cfg_cmd, f7); V(struct msm_vfe_axi_stream_release_cmd, f8); V(struct msm_vfe_input_cfg, f9);
V(struct msm_vfe_axi_src_state, f10); V(struct msm_vfe_stats_stream_request_cmd, f11);
V(struct msm_vfe_stats_stream_cfg_cmd, f12); V(struct msm_vfe_stats_stream_release_cmd, f13);
V(struct msm_vfe_axi_stream_update_cmd, f14); V(struct msm_isp_event_data, f15);
V(struct msm_buf_mngr_info, g1); V(struct msm_camera_v4l2_ioctl_t, h1); V(struct msm_cpp_frame_info_t, h2);
V(struct cpp_hw_info, h3); V(struct msm_cpp_stream_buff_info_t, h4); V(struct msm_pproc_queue_buf_info, h5);
V(struct msm_cpp_buffer_info_t, h6); V(struct msm_cpp_frame_strip_info, h7);
V(struct msm_v4l2_event_data, i1); V(struct v4l2_event, i2); V(struct v4l2_plane, i3);
V(struct msm_jpeg_ctrl_cmd, j1); V(struct msm_jpeg_buf, j2); V(struct msm_jpeg_hw_cmd, j3); V(struct msm_jpeg_hw_cmds, j4);
#ifdef CLOCK_IN_HDR
V(struct msm_cpp_clock_settings_t, h8);
#endif
