
import 'package:flutter/material.dart';

class QuizPlayStyle{
  /// 文字大小的倍数
  final double fontSizeMultiple;

  /// 音标用的字体
  final String? fontPhonetic;


  /// 主要背景颜色，用于应用的主要背景区域
  final Color cBgPrimary;
  // 次要背景颜色，用于区分不同内容区域
  final Color cBgSecondary;
  /// 第三级背景色，用于卡片和表单元素
  final Color cBgTertiary;
  /// 第三级背景色，用于卡片和表单元素
  final Color cBgQuaternary;
  /// 品牌背景色，用于强调品牌的区域
  final Color cBgBrand;
  /// 悬停状态背景色，用于交互元素的悬停效果
  final Color cBgHover;
  /// 激活背景色，用于交互元素的激活状态
  final Color cBgActive;
  /// 禁用背景色，用于禁用状态的元素
  final Color cBgDisabled;
  /// 纯色背景
  final Color cBgSolid;

  /// 主要文本色，用于标题和重要内容
  final Color cTextPrimary;
  /// 次要文本色，用于正文和描述性内容
  final Color cTextSecondary;
  /// 三级文本色，用于辅助信息和次要内容
  final Color cTextTertiary;
  /// 第四级文本色，用于辅助信息和次要内容
  final Color cTextQuaternary;

  /// 禁用状态文本色，用于不可交互的文本元素
  final Color cTextDisabled;
  /// 反色文本，用于高对比度背景上的文本
  final Color cTextInverse;
  /// 品牌文本色，用于强调品牌的文本元素
  final Color cTextBrand;
  /// 链接文本色，用于可点击的链接
  final Color cTextLink;
  /// 链接悬停文本色，用于链接的悬停状态
  final Color cTextLinkHover;

  /// 主要表面色，用于卡片和弹出窗口
  final Color cSurfacePrimary;
  /// 次要表面色，用于次要卡片和面板
  final Color cSurfaceSecondary;
  /// 第三表面色，用于嵌套卡片和面板
  final Color cSurfaceTertiary;
  /// 第四表面色，用于嵌套卡片和面板
  final Color cSurfaceQuaternary;
  /// 第五表面色，用于嵌套卡片和面板
  final Color cSurfaceQuinary;
  /// 品牌表面色，用于强调品牌的UI元素
  final Color cSurfaceBrand;
  /// 成功表面色，用于表示成功状态的UI元素
  final Color cSurfaceSuccess;
  /// 警告表面色，用于表示警告状态的UI元素
  final Color cSurfaceWarning;
  /// 错误表面色，用于表示错误状态的UI元素
  final Color cSurfaceError;
  /// 信息表面色，用于表示信息状态的UI元素
  final Color cSurfaceInfo;
  final Color cSurfaceThin;
  final Color cSurfaceLayerBase;
  final Color cSurfaceLayerBase2;
  final Color cSurfaceLayerElevated;
  final Color cSurfaceLayerElevated2;
  final Color cSurfaceLayerDarken;

  /// 主要边框色，用于大多数UI元素的边框
  final Color cBorderPrimary;
  /// 次要边框色，用于次要UI元素的边框
  final Color cBorderSecondary;
  /// 第三级边框色，用于嵌套UI元素的边框
  final Color cBorderTertiary;
  /// 第四级边框色，用于嵌套UI元素的边框
  final Color cBorderQuaternary;
  /// 品牌边框色，用于强调品牌的边框
  final Color cBorderBrand;
  /// 焦点边框色，用于表示当前聚焦的UI元素
  final Color cBorderFocus;
  /// 禁用边框色，用于禁用状态的的边框
  final Color cBorderDisabled;
  final Color cBorderSubtle;
  final Color cBorderDefault;
  final Color cBorderThin;

  /// 成功状态的背景色，用于成功消息和通知
  final Color cFeedbackSuccessBackground;
  /// 成功状态的边框色，用于成功消息和通知
  final Color cFeedbackSuccessBorder;
  /// 成功状态的文本色，用于成功消息和通知
  final Color cFeedbackSuccessText;
  /// 成功状态的图标色，用于成功消息和通知
  final Color cFeedbackSuccessIcon;
  /// 成功状态的背景色，用于做题状态
  final Color cQuizSuccessBackground;
  /// 成功状态的边框色，用于做题状态
  final Color cQuizSuccessBorder;



  /// 警告状态的背景色，用于警告消息和通知
  final Color cFeedbackWarningBackground;
  /// 警告状态的边框色，用于警告消息和通知
  final Color cFeedbackWarningBorder; 
  /// 警告状态的文本色，用于警告消息和通知
  final Color cFeedbackWarningText;
  /// 警告状态的图标色，用于警告消息和通知
  final Color cFeedbackWarningIcon;
  /// 警告状态的背景色，用于做题状态
  final Color cQuizWarningBackground;
  /// 警告状态的边框色，用于做题状态
  final Color cQuizWarningBorder;

  /// 错误状态的文本色，用于错误消息和通知
  final Color cFeedbackErrorText;
  /// 错误状态的图标色，用于错误消息和通知
  final Color cFeedbackErrorIcon;
  /// 错误状态的背景色，用于错误消息和通知
  final Color cFeedbackErrorBackground;
  /// 错误状态的边框色，用于错误消息和通知
  final Color cFeedbackErrorBorder;
  /// 错误状态的背景色，用于错误消息和通知
  final Color cQuizErrorBackground;
  /// 错误状态的边框色，用于错误消息和通知
  final Color cQuizErrorBorder;

  /// 信息状态的背景色，用于信息消息和通知
  final Color cFeedbackInfoBackground;
  /// 信息状态的边框色，用于信息消息和通知
  final Color cFeedbackInfoBorder;
  /// 信息状态的文本色，用于信息消息和通知
  final Color cFeedbackInfoText;
  /// 信息状态的图标色，用于信息消息和通知
  final Color cFeedbackInfoIcon;

  /// 信息状态的背景色，用于信息消息和通知
  final Color cFeedbackDefaultBackground;
  /// 信息状态的边框色，用于信息消息和通知
  final Color cFeedbackDefaultBorder;
  /// 信息状态的文本色，用于信息消息和通知
  final Color cFeedbackDefaultText;
  /// 信息状态的图标色，用于信息消息和通知
  final Color cFeedbackDefaultIcon;
  /// 信息状态的背景色，用于做题状态
  final Color cQuizDefaultBackground;
  /// 信息状态的边框色，用于做题状态
  final Color cQuizDefaultBorder;

  final Color cInverseBg;
  final Color cInverseSurface;
  final Color cInversePrimary;
  final Color cInverseGray;
  final Color cInverseOverlay;
  final Color cInverseTextDark;
  final Color cInverseTextLight;
final Color cSurfacePlayerBackground;
final Color cBorderDark;
final Color cSurfacePlayerOverlay;
final Color cZhenxieColorPrimary;

  

  const QuizPlayStyle({
    this.fontSizeMultiple = 1.0,
    this.fontPhonetic,
    this.cBgPrimary = const Color(0xFF0E0F0F),
    this.cBgSecondary = const Color(0xFF18191A),
    this.cBgTertiary = const Color(0xFF222325),
    this.cBgQuaternary = const Color(0xFF2C2D2F),
    this.cBgBrand = const Color(0xFF38BDF8),
    this.cBgHover = const Color(0xFF2C2D2F),
    this.cBgActive = const Color(0xFF3A3C3F),
    this.cBgDisabled = const Color(0xFF18191A),
    this.cBgSolid = Colors.black,
    this.cTextPrimary = const Color(0xFFFDFDFD),
    this.cTextSecondary = const Color(0xFFCACACE),
    this.cTextTertiary = const Color(0xFFC9CED4),
    this.cTextQuaternary = const Color(0xFF5B6167),
    this.cTextDisabled = const Color(0xFF61646A),
    this.cTextInverse = const Color(0xFF0E0F0F),
    this.cTextBrand = const Color(0xFF38BDF8),
    this.cTextLink = const Color(0xFF38BDF8),
    this.cTextLinkHover = const Color(0xFF2563EB),
    this.cSurfacePrimary = const Color(0xFF222325),
    this.cSurfaceSecondary = const Color(0xFF2C2D2F),
    this.cSurfaceTertiary = const Color(0xFF3A3C3F),
    this.cSurfaceQuaternary = const Color(0xFF46494C),
    this.cSurfaceQuinary = const Color(0xFF5B6167),
    this.cSurfaceBrand = const Color(0xFF38BDF8),
    this.cSurfaceSuccess = const Color(0xFF22C55E),
    this.cSurfaceWarning = const Color(0xFFF59E0B),
    this.cSurfaceError = const Color(0xFFEF4444),
    this.cSurfaceInfo = const Color(0xFF3B82F6),

    this.cSurfaceThin = const Color(0x0DFFFFFF),
    this.cSurfaceLayerBase = const Color(0x0DFFFFFF),
    this.cSurfaceLayerBase2 = const Color(0x1AFFFFFF),
    this.cSurfaceLayerElevated = const Color(0x1AFFFFFF),
    this.cSurfaceLayerElevated2 = const Color(0x0DFFFFFF),
    this.cSurfaceLayerDarken = const Color(0x4D000000),

    this.cBorderPrimary = const Color(0xFF2C2D2F),
    this.cBorderSecondary = const Color(0xFF2C2D2F),
    this.cBorderTertiary = const Color(0xFF5B6167),
    this.cBorderQuaternary = const Color(0xFFD0D7DF),
    this.cBorderBrand = const Color(0xFF38BDF8),
    this.cBorderFocus = const Color(0xFF38BDF8),
    this.cBorderDisabled = const Color(0xFFFFFFFF),
    this.cBorderSubtle = const Color(0xFFFFFFFF),
    this.cBorderDefault = const Color(0xFF000000),
    this.cBorderThin = const Color(0x0DFFFFFF),
    this.cFeedbackSuccessBackground = const Color(0xFF22C55E),
    this.cFeedbackSuccessBorder = const Color(0xFF22C55E),
    this.cFeedbackSuccessText = const Color(0xFFFDFDFD),
    this.cFeedbackSuccessIcon = const Color(0xFFFDFDFD),
    this.cQuizSuccessBackground = const Color(0xFF22C55E),
    this.cQuizSuccessBorder = const Color(0xFF22C55E),
    this.cFeedbackWarningBackground = const Color(0xFFF59E0B),
    this.cFeedbackWarningBorder = const Color(0xFFF59E0B),
    this.cFeedbackWarningText = const Color(0xFFFDFDFD),
    this.cFeedbackWarningIcon = const Color(0xFFFDFDFD),
    this.cQuizWarningBackground = const Color(0xFFF59E0B),
    this.cQuizWarningBorder = const Color(0xFFF59E0B),
    this.cFeedbackErrorText = const Color(0xFFFDFDFD),
    this.cFeedbackErrorIcon = const Color(0xFFFDFDFD),
    this.cFeedbackErrorBackground = const Color(0xFFEF4444),
    this.cFeedbackErrorBorder = const Color(0xFFEF4444),
    this.cQuizErrorBackground = const Color(0xFFEF4444),
    this.cQuizErrorBorder = const Color(0xFFEF4444),
    this.cFeedbackInfoBackground = const Color(0xFF3B82F6),
    this.cFeedbackInfoBorder = const Color(0xFF3B82F6),
    this.cFeedbackInfoText = const Color(0xFFFDFDFD),
    this.cFeedbackInfoIcon = const Color(0xFFFDFDFD),
    this.cFeedbackDefaultBackground = const Color(0xFF222325),
    this.cFeedbackDefaultBorder = const Color(0xFF222325),
    this.cFeedbackDefaultText = const Color(0xFFFDFDFD),
    this.cFeedbackDefaultIcon = const Color(0xFFFDFDFD),

    this.cQuizDefaultBackground = const Color(0xFF222325),
    this.cQuizDefaultBorder = const Color(0xFF222325),

    this.cInverseBg = const Color(0xFFFFFFFF),
    this.cInverseSurface = const Color(0xFFFFFFFF),
    this.cInversePrimary = const Color(0xFF38BDF8),
    this.cInverseGray = const Color(0xFFACB5BC),
    this.cInverseOverlay = const Color(0xFF000000),
    this.cInverseTextDark = const Color(0xFF131617),
    this.cInverseTextLight = const Color(0xFFFFFFFF),
  
    this.cSurfacePlayerBackground = const Color(0xFF222325),
    this.cBorderDark = const Color(0xFF2C2D2F),
    this.cSurfacePlayerOverlay = const Color(0xFF222325),
    this.cZhenxieColorPrimary = const Color(0xFFD4AF37),
  });
}

// AppTheme.cBgPrimary: const Color(0xFF0E0F0F),
//   AppTheme.cBgSecondary: const Color(0xFF18191A),
//   AppTheme.cBgTertiary: const Color(0xFF222325),
//   AppTheme.cBgQuaternary: const Color(0xFF2C2D2F),
//   AppTheme.cBgBrand: const Color(0xFF38BDF8),
//   AppTheme.cBgHover: const Color(0xFF2C2D2F),
//   AppTheme.cBgActive: const Color(0xFF3A3C3F),
//   AppTheme.cBgDisabled: const Color(0xFF18191A),
//   AppTheme.cBgSolid: Colors.black,

//   // ----------- 文字颜色 ---------------
//   AppTheme.cTextPrimary: const Color(0xFFFDFDFD),
//   AppTheme.cTextSecondary: const Color(0xFFCACACE),
//   AppTheme.cTextTertiary: const Color(0xFFC9CED4),
//   AppTheme.cTextDisabled: const Color(0xFF61646A),
//   AppTheme.cTextInverse: const Color(0xFF0E0F0F),
//   AppTheme.cTextBrand: const Color(0xFF38BDF8),
//   AppTheme.cTextLink: const Color(0xFF60A5FA),
//   AppTheme.cTextLinkHover: const Color(0xFF93C5FD),

//   // -------------- 边框颜色 ---------------
//   AppTheme.cBorderPrimary: const Color(0xFF2C2D2F),
//   AppTheme.cBorderSecondary: const Color(0xFF3A3C3F),
//   AppTheme.cBorderBrand: const Color(0xFF38BDF8),
//   AppTheme.cBorderFocus: const Color(0xFF0284C7),
//   AppTheme.cBorderDisabled: const Color(0xFF2C2D2F),

//   // --------------- 表面色 ---------------
//   AppTheme.cSurfacePrimary: const Color(0xFF0E0F0F),
//   AppTheme.cSurfaceSecondary: const Color(0xFF18191A),
//   AppTheme.cSurfaceTertiary: const Color(0xFF222325),
//    AppTheme.cSurfaceQuaternary: const Color(0xFFE8EDF4),
//    AppTheme.cSurfaceQuinary: const Color(0xFF5B6167),
//   AppTheme.cSurfaceBrand: const Color(0xFF38BDF8),
//   AppTheme.cSurfaceSuccess: const Color(0xFF16A34A),
//   AppTheme.cSurfaceWarning: const Color(0xFFD97706),
//   AppTheme.cSurfaceError: const Color(0xFFDC2626),
//   AppTheme.cSurfaceInfo: const Color(0xFF2563EB),

//   // --------------- 成功色 ---------------
//   AppTheme.cFeedbackSuccessBackground: const Color(0xFF00D492).withValues(alpha: 0.2),
//   AppTheme.cFeedbackSuccessBorder: const Color(0xFF00BC7D),
//   AppTheme.cFeedbackSuccessText: const Color(0xFF00BC7D),
//   AppTheme.cFeedbackSuccessIcon: const Color(0xFF00BC7D),
//   AppTheme.cQuizSuccessBackground: const Color(0xFF052E16),
//   AppTheme.cQuizSuccessBorder: const Color(0xFF16A34A),
  

//   // --------------- 警告色 ---------------
//   AppTheme.cFeedbackWarningBackground: const Color(0xFFFBBF24).withValues(alpha: 0.2),
//   AppTheme.cFeedbackWarningBorder: const Color(0xFFF59E0B),
//   AppTheme.cFeedbackWarningText: const Color(0xFFF59E0B),
//   AppTheme.cFeedbackWarningIcon: const Color(0xFFF59E0B),
//   AppTheme.cQuizWarningBackground: const Color(0xFF083344),
//   AppTheme.cQuizWarningBorder: const Color(0xFF06B6D4),

//   // --------------- 错误色 ---------------
//   AppTheme.cFeedbackErrorBackground: const Color(0xFFFB7185).withValues(alpha: 0.2),
//   AppTheme.cFeedbackErrorBorder: const Color(0xFFF43F5E),
//   AppTheme.cFeedbackErrorText: const Color(0xFFF43F5E),
//   AppTheme.cFeedbackErrorIcon: const Color(0xFFF43F5E),
//   AppTheme.cQuizErrorBackground: const Color(0xFF3C0615),
//   AppTheme.cQuizErrorBorder: const Color(0xFFF43F5E),

//   // --------------- 信息色 ---------------
//   AppTheme.cFeedbackInfoBackground: const Color(0xFF38BDF8).withValues(alpha: 0.2),
//   AppTheme.cFeedbackInfoBorder: const Color(0xFF0EA5E9),
//   AppTheme.cFeedbackInfoText: const Color(0xFF0EA5E9),
//   AppTheme.cFeedbackInfoIcon: const Color(0xFF0EA5E9),

//   // --------------- 信息状态默认色 ---------------
//   AppTheme.cFeedbackDefaultBackground: const Color(0xFF878A90).withValues(alpha: 0.2),
//   AppTheme.cFeedbackDefaultBorder: const Color(0xFFCACACE),
//   AppTheme.cFeedbackDefaultText: const Color(0xFFCACACE),
//   AppTheme.cFeedbackDefaultIcon: const Color(0xFFCACACE),
//   AppTheme.cQuizDefaultBackground: const Color(0xFF46494C),
//   AppTheme.cQuizDefaultBorder: const Color(0xFFACB5BC),


  // AppTheme.cInverseBg: const Color(0xFFFFFFFF),
  // AppTheme.cInverseSurface: const Color(0xFFFFFFFF),
  // AppTheme.cInversePrimary: const Color(0xFF38BDF8),
  // AppTheme.cInverseGray: const Color(0xFFACB5BC),
  // AppTheme.cInverseOverlay: const Color(0xFF000000).withValues(alpha: 0.65),
  // AppTheme.cInverseTextDark: const Color(0xFF131617),
  // AppTheme.cInverseTextLight: const Color(0xFFFFFFFF),
